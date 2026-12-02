-- Camada Silver: padronizacao do prontuario clinico e flags de validade/consistencia
SELECT
    TRIM(id_prontuario) AS id_prontuario,
    TRIM(id_atendimento) AS id_atendimento,
    TRIM(cid_10) AS cid_10,
    NULLIF(TRIM(COALESCE(especialidade, '')), '') AS especialidade,
    CAST(data_hora_consulta AS TIMESTAMP) AS data_hora_consulta,
    CAST(data_hora_alta AS TIMESTAMP) AS data_hora_alta,
    UPPER(TRIM(status_evolucao)) AS status_evolucao,
    REGEXP_MATCHES(TRIM(COALESCE(cid_10, '')), '^[A-Z][0-9]{2}(\.[0-9A-Z]{1,2})?$') AS is_cid_valido,
    (NULLIF(TRIM(COALESCE(especialidade, '')), '') IS NOT NULL) AS is_especialidade_valida,
    (CAST(data_hora_alta AS TIMESTAMP) >= CAST(data_hora_consulta AS TIMESTAMP)) AS is_horario_consistente
FROM {{ source('hospital_raw', 'prontuario') }}
