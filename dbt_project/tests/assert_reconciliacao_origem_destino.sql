-- Teste Singular de QA de Dados: Reconciliacao Origem -> Destino (Gold + Quarentena)
-- No dbt, o teste PASSA quando retorna ZERO linhas.
-- Comprova que 100% dos atendimentos unicos da origem (recepcao + prontuarios orfaos)
-- estao contabilizados exatamente uma vez entre fct_atendimento_ouro e qrt_atendimento_quarentena.

WITH origem_unica AS (
    SELECT DISTINCT TRIM(id_atendimento) AS id_atendimento FROM {{ source('hospital_raw', 'recepcao') }}
    UNION
    SELECT DISTINCT TRIM(id_atendimento) AS id_atendimento FROM {{ source('hospital_raw', 'prontuario') }}
),
destino_total AS (
    SELECT id_atendimento FROM {{ ref('fct_atendimento_ouro') }}
    UNION ALL
    SELECT id_atendimento FROM {{ ref('qrt_atendimento_quarentena') }}
),
contagens AS (
    SELECT
        (SELECT COUNT(*) FROM origem_unica) AS qtd_origem,
        (SELECT COUNT(*) FROM destino_total) AS qtd_destino,
        (SELECT COUNT(DISTINCT id_atendimento) FROM destino_total) AS qtd_destino_distinto
)
SELECT *
FROM contagens
WHERE qtd_origem <> qtd_destino
   OR qtd_destino <> qtd_destino_distinto
