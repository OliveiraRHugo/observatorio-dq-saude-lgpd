-- sql_qa_e_profiling/02_reconciliacao_origem_destino.sql
-- Evidencia formal de QA de Dados / Data Tester: Reconciliacao em 3 Niveis
-- Nivel 1: Volumetria (Origem unica = Gold + Quarentena)
-- Nivel 2: Integridade de chaves (Diff com EXCEPT = 0 linhas)

WITH origem_unica AS (
    SELECT DISTINCT TRIM(id_atendimento) AS id_atendimento FROM raw.recepcao
    UNION
    SELECT DISTINCT TRIM(id_atendimento) AS id_atendimento FROM raw.prontuario
),
gold_ids AS (
    SELECT id_atendimento FROM gold.fct_atendimento_ouro
),
qrt_ids AS (
    SELECT id_atendimento FROM gold.qrt_atendimento_quarentena
),
faltantes AS (
    SELECT id_atendimento FROM origem_unica
    EXCEPT
    (SELECT id_atendimento FROM gold_ids UNION ALL SELECT id_atendimento FROM qrt_ids)
)
SELECT
    (SELECT COUNT(*) FROM origem_unica) AS qtd_origem_unica,
    (SELECT COUNT(*) FROM gold_ids) AS qtd_gold,
    (SELECT COUNT(*) FROM qrt_ids) AS qtd_quarentena,
    (SELECT COUNT(*) FROM gold_ids) + (SELECT COUNT(*) FROM qrt_ids) AS total_destino,
    (SELECT COUNT(*) FROM faltantes) AS chaves_perdidas,
    CASE
        WHEN (SELECT COUNT(*) FROM origem_unica) = ((SELECT COUNT(*) FROM gold_ids) + (SELECT COUNT(*) FROM qrt_ids))
         AND (SELECT COUNT(*) FROM faltantes) = 0
        THEN 'APROVADO (100% RECONCILIADO)'
        ELSE 'REPROVADO (DIVERGENCIA)'
    END AS parecer_qa
