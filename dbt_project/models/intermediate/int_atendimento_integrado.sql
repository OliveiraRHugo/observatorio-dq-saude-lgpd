{{
  config(materialized = 'ephemeral')
}}

-- Camada Intermediaria Ephemeral: injetada como CTE no modelo Gold sem criar objeto fisico no banco.
-- Centraliza integracao Silver (Recepcao + Prontuario + Faturamento) e flags de aprovacao.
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
    (
        r.is_cpf_valido
        AND r.is_unidade_valida
        AND r.is_nasc_valido
        AND r.is_dentro_sla_24h
        AND p.is_cid_valido
        AND p.is_especialidade_valida
        AND p.is_horario_consistente
        AND COALESCE(f.is_valor_valido, TRUE)
        AND COALESCE(f.is_sigtap_valido, TRUE)
    ) AS is_aprovado_gold
FROM {{ ref('stg_recepcao') }} r
INNER JOIN {{ ref('stg_prontuario') }} p
    ON r.id_atendimento = p.id_atendimento
LEFT JOIN {{ ref('stg_faturamento') }} f
    ON r.id_atendimento = f.id_atendimento
