{{
  config(
    materialized = 'incremental',
    unique_key = 'id_atendimento',
    incremental_strategy = 'merge',
    on_schema_change = 'fail'
  )
}}

-- Camada Gold: tabela fato idempotente com minimizacao LGPD (CPF mascarado, CNS hash, faixa etaria, sem nome)
WITH integrado AS (
    SELECT
        r.id_atendimento,
        r.id_paciente,
        -- Minimizacao LGPD: mascara de CPF e hash SHA-256 de CNS (nome_paciente suprimido)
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
        r.criado_em,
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
    id_atendimento,
    id_paciente,
    cpf_mascarado,
    cns_hash,
    faixa_etaria,
    unidade_saude,
    data_hora_chegada,
    id_prontuario,
    cid_10_grupo,
    especialidade,
    data_hora_consulta,
    data_hora_alta,
    status_evolucao,
    id_guia,
    codigo_sigtap,
    valor_procedimento,
    tempo_espera_min,
    tempo_consulta_min,
    CURRENT_TIMESTAMP AS processado_em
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
