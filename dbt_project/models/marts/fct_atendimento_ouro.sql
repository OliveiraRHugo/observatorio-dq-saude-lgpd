{{
  config(
    materialized = 'incremental',
    unique_key = 'sk_atendimento',
    incremental_strategy = 'merge',
    on_schema_change = 'fail'
  )
}}

-- Camada Gold: tabela fato idempotente com Surrogate Key, Contrato de Dados (enforced) e minimizacao LGPD
WITH integrado AS (
    SELECT
        {{ dbt_utils.generate_surrogate_key(['r.unidade_saude', 'r.id_atendimento']) }} AS sk_atendimento,
        r.id_atendimento,
        r.id_paciente,
        '***.***.' || SUBSTR(r.cpf_limpo, 7, 3) || '-' || SUBSTR(r.cpf_limpo, 10, 2) AS cpf_mascarado,
        SHA256(r.cns_paciente) AS cns_hash,
        CASE
            WHEN DATE_DIFF('year', r.data_nascimento, CURRENT_DATE) < 18 THEN '0-17'
            WHEN DATE_DIFF('year', r.data_nascimento, CURRENT_DATE) < 40 THEN '18-39'
            WHEN DATE_DIFF('year', r.data_nascimento, CURRENT_DATE) < 60 THEN '40-59'
            ELSE '60+'
        END AS faixa_etaria,
        r.unidade_saude,
        r.data_hora_chegada,
        p.id_prontuario,
        SUBSTR(p.cid_10, 1, 3) AS cid_10_grupo,
        p.especialidade,
        p.data_hora_consulta,
        p.data_hora_alta,
        p.status_evolucao,
        f.id_guia,
        f.codigo_sigtap,
        f.valor_procedimento,
        ROUND(EXTRACT(EPOCH FROM (p.data_hora_consulta - r.data_hora_chegada)) / 60.0, 1) AS tempo_espera_min,
        ROUND(EXTRACT(EPOCH FROM (p.data_hora_alta - p.data_hora_consulta)) / 60.0, 1) AS tempo_consulta_min,
        r.is_cpf_valido,
        r.is_unidade_valida,
        r.is_nasc_valido,
        r.is_dentro_sla_24h,
        p.is_cid_valido,
        p.is_especialidade_valida,
        p.is_horario_consistente,
        COALESCE(f.is_valor_valido, TRUE) AS is_valor_valido,
        COALESCE(f.is_sigtap_valido, TRUE) AS is_sigtap_valido
    FROM {{ ref('stg_recepcao') }} r
    INNER JOIN {{ ref('stg_prontuario') }} p
        ON r.id_atendimento = p.id_atendimento
    LEFT JOIN {{ ref('stg_faturamento') }} f
        ON r.id_atendimento = f.id_atendimento
)
SELECT
    CAST(sk_atendimento AS VARCHAR) AS sk_atendimento,
    CAST(id_atendimento AS VARCHAR) AS id_atendimento,
    CAST(id_paciente AS VARCHAR) AS id_paciente,
    CAST(cpf_mascarado AS VARCHAR) AS cpf_mascarado,
    CAST(cns_hash AS VARCHAR) AS cns_hash,
    CAST(faixa_etaria AS VARCHAR) AS faixa_etaria,
    CAST(unidade_saude AS VARCHAR) AS unidade_saude,
    CAST(data_hora_chegada AS TIMESTAMP) AS data_hora_chegada,
    CAST(id_prontuario AS VARCHAR) AS id_prontuario,
    CAST(cid_10_grupo AS VARCHAR) AS cid_10_grupo,
    CAST(especialidade AS VARCHAR) AS especialidade,
    CAST(data_hora_consulta AS TIMESTAMP) AS data_hora_consulta,
    CAST(data_hora_alta AS TIMESTAMP) AS data_hora_alta,
    CAST(status_evolucao AS VARCHAR) AS status_evolucao,
    CAST(id_guia AS VARCHAR) AS id_guia,
    CAST(codigo_sigtap AS VARCHAR) AS codigo_sigtap,
    CAST(valor_procedimento AS DECIMAL(10,2)) AS valor_procedimento,
    CAST(tempo_espera_min AS DOUBLE) AS tempo_espera_min,
    CAST(tempo_consulta_min AS DOUBLE) AS tempo_consulta_min,
    CAST(CURRENT_TIMESTAMP AS TIMESTAMP) AS processado_em
FROM integrado
WHERE is_cpf_valido
  AND is_unidade_valida
  AND is_nasc_valido
  AND is_dentro_sla_24h
  AND is_cid_valido
  AND is_especialidade_valida
  AND is_horario_consistente
  AND is_valor_valido
  AND is_sigtap_valido
