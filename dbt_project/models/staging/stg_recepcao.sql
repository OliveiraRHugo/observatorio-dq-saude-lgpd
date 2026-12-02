-- Camada Silver: padronizacao + deduplicacao deterministica (1a camada de idempotencia)
WITH ordenado AS (
    SELECT
        TRIM(id_atendimento) AS id_atendimento,
        TRIM(id_paciente) AS id_paciente,
        NULLIF(REGEXP_REPLACE(TRIM(COALESCE(cpf_paciente, '')), '[^0-9]', '', 'g'), '') AS cpf_limpo,
        TRIM(cns_paciente) AS cns_paciente,
        TRIM(nome_paciente) AS nome_paciente,
        CAST(data_nascimento AS DATE) AS data_nascimento,
        CAST(data_hora_chegada AS TIMESTAMP) AS data_hora_chegada,
        TRIM(unidade_saude) AS unidade_saude,
        CAST(criado_em AS TIMESTAMP) AS criado_em,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(id_atendimento)
            ORDER BY CAST(criado_em AS TIMESTAMP) DESC
        ) AS rn
    FROM {{ source('hospital_raw', 'recepcao') }}
)
SELECT
    id_atendimento,
    id_paciente,
    cpf_limpo,
    cns_paciente,
    nome_paciente,
    data_nascimento,
    data_hora_chegada,
    unidade_saude,
    criado_em,
    ROUND(EXTRACT(EPOCH FROM (criado_em - data_hora_chegada)) / 3600.0, 2) AS atraso_ingestao_horas,
    -- Flags de qualidade para roteamento Gold vs Quarentena
    (cpf_limpo IS NOT NULL AND LENGTH(cpf_limpo) = 11
     AND cpf_limpo NOT IN ('00000000000', '11111111111', '99999999999')) AS is_cpf_valido,
    (unidade_saude IN ('Unidade Recife', 'Unidade Olinda', 'Unidade Jaboatão')) AS is_unidade_valida,
    (data_nascimento <= CURRENT_DATE AND data_nascimento >= DATE '1906-01-01') AS is_nasc_valido,
    (EXTRACT(EPOCH FROM (criado_em - data_hora_chegada)) / 3600.0 <= 24.0) AS is_dentro_sla_24h
FROM ordenado
WHERE rn = 1
