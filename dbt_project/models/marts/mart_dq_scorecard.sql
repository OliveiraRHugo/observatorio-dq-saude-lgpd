-- Camada Gold: tabela consolidada de KQIs com Surrogate Key por regra de qualidade
WITH base AS (
    SELECT 'Completude' AS dimensao, 'raw.recepcao' AS tabela, 'CPF preenchido' AS regra,
           COUNT(*) AS registros_avaliados,
           SUM(CASE WHEN cpf_paciente IS NOT NULL AND TRIM(cpf_paciente) <> '' THEN 1 ELSE 0 END) AS registros_validos
    FROM {{ source('hospital_raw', 'recepcao') }}
    UNION ALL
    SELECT 'Completude', 'raw.prontuario', 'Especialidade preenchida',
           COUNT(*),
           SUM(CASE WHEN especialidade IS NOT NULL AND TRIM(especialidade) <> '' THEN 1 ELSE 0 END)
    FROM {{ source('hospital_raw', 'prontuario') }}
    UNION ALL
    SELECT 'Unicidade', 'raw.recepcao', 'id_atendimento unico',
           COUNT(*), COUNT(DISTINCT id_atendimento)
    FROM {{ source('hospital_raw', 'recepcao') }}
    UNION ALL
    SELECT 'Validade', 'raw.recepcao', 'CPF e Unidade validos',
           COUNT(*),
           SUM(CASE WHEN is_cpf_valido AND is_unidade_valida THEN 1 ELSE 0 END)
    FROM {{ ref('stg_recepcao') }}
    UNION ALL
    SELECT 'Validade', 'raw.prontuario', 'CID-10 padrao oficial',
           COUNT(*),
           SUM(CASE WHEN is_cid_valido THEN 1 ELSE 0 END)
    FROM {{ ref('stg_prontuario') }}
    UNION ALL
    SELECT 'Validade', 'raw.faturamento_sus', 'Valor > 0 e SIGTAP 10 digitos',
           COUNT(*),
           SUM(CASE WHEN is_valor_valido AND is_sigtap_valido THEN 1 ELSE 0 END)
    FROM {{ ref('stg_faturamento') }}
    UNION ALL
    SELECT 'Consistencia', 'raw.prontuario', 'Alta >= Consulta e sem orfaos',
           COUNT(*),
           SUM(CASE WHEN p.is_horario_consistente AND r.id_atendimento IS NOT NULL THEN 1 ELSE 0 END)
    FROM {{ ref('stg_prontuario') }} p
    LEFT JOIN {{ ref('stg_recepcao') }} r ON p.id_atendimento = r.id_atendimento
    UNION ALL
    SELECT 'Acuracia', 'raw.recepcao', 'Data nascimento plausivel',
           COUNT(*),
           SUM(CASE WHEN is_nasc_valido THEN 1 ELSE 0 END)
    FROM {{ ref('stg_recepcao') }}
    UNION ALL
    SELECT 'Tempestividade', 'raw.recepcao', 'SLA ingestao <= 24h',
           COUNT(*),
           SUM(CASE WHEN is_dentro_sla_24h THEN 1 ELSE 0 END)
    FROM {{ ref('stg_recepcao') }}
)
SELECT
    {{ dbt_utils.generate_surrogate_key(['dimensao', 'tabela', 'regra']) }} AS sk_regra_dq,
    dimensao,
    tabela,
    regra,
    registros_avaliados,
    registros_validos,
    (registros_avaliados - registros_validos) AS registros_reprovados,
    ROUND(100.0 * registros_validos / registros_avaliados, 2) AS kqi_score_pct,
    CASE WHEN 100.0 * registros_validos / registros_avaliados >= 95.0 THEN 'DENTRO_SLA' ELSE 'FORA_SLA' END AS status_sla,
    CURRENT_TIMESTAMP AS atualizado_em
FROM base
