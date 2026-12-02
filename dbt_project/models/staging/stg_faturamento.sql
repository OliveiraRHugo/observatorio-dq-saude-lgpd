-- Camada Silver: padronizacao do faturamento SUS e validacao de valor e SIGTAP
SELECT
    TRIM(id_guia) AS id_guia,
    TRIM(id_atendimento) AS id_atendimento,
    TRIM(codigo_sigtap) AS codigo_sigtap,
    CAST(valor_procedimento AS DECIMAL(10,2)) AS valor_procedimento,
    CAST(data_envio_fatura AS TIMESTAMP) AS data_envio_fatura,
    (CAST(valor_procedimento AS DECIMAL(10,2)) > 0) AS is_valor_valido,
    (LENGTH(TRIM(COALESCE(codigo_sigtap, ''))) = 10) AS is_sigtap_valido
FROM {{ source('hospital_raw', 'faturamento_sus') }}
