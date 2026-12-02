-- sql_qa_e_profiling/01_data_profiling_6_dimensoes.sql
-- Diagnostico inicial (Linha de Base) das 6 Dimensoes de Data Quality no DuckDB
-- Meta de SLA do projeto: KQI >= 95.00%

WITH profiling_unificado AS (

    -- 1. COMPLETUDE: CPF preenchido na recepcao
    SELECT
        'Completude' AS dimensao,
        'raw.recepcao' AS tabela,
        'CPF preenchido (nao nulo / nao vazio)' AS regra_avaliada,
        COUNT(*) AS total_registros,
        SUM(CASE WHEN cpf_paciente IS NULL OR TRIM(cpf_paciente) = '' THEN 1 ELSE 0 END) AS qtd_falhas
    FROM raw.recepcao

    UNION ALL

    -- 1b. COMPLETUDE: Especialidade preenchida no prontuario
    SELECT
        'Completude',
        'raw.prontuario',
        'Especialidade preenchida',
        COUNT(*),
        SUM(CASE WHEN especialidade IS NULL OR TRIM(especialidade) = '' THEN 1 ELSE 0 END)
    FROM raw.prontuario

    UNION ALL

    -- 2. UNICIDADE: Chaves primarias unicas na recepcao (deteccao de falha de idempotencia)
    SELECT
        'Unicidade',
        'raw.recepcao',
        'id_atendimento unico (sem duplicidade)',
        COUNT(*),
        COUNT(*) - COUNT(DISTINCT id_atendimento)
    FROM raw.recepcao

    UNION ALL

    -- 3a. VALIDADE: Formato de CPF (11 digitos, sem sequencia repetida)
    SELECT
        'Validade',
        'raw.recepcao',
        'CPF valido (11 digitos, sem repeticao)',
        COUNT(*),
        SUM(CASE
            WHEN cpf_paciente IS NOT NULL AND TRIM(cpf_paciente) <> ''
             AND (LENGTH(TRIM(cpf_paciente)) <> 11
                  OR TRIM(cpf_paciente) IN ('00000000000','11111111111','99999999999'))
            THEN 1 ELSE 0
        END)
    FROM raw.recepcao

    UNION ALL

    -- 3b. VALIDADE: Unidade de saude dentro do dominio oficial
    SELECT
        'Validade',
        'raw.recepcao',
        'Unidade dentro do dominio oficial',
        COUNT(*),
        SUM(CASE WHEN unidade_saude NOT IN ('Unidade Recife', 'Unidade Olinda', 'Unidade Jaboatão') THEN 1 ELSE 0 END)
    FROM raw.recepcao

    UNION ALL

    -- 3c. VALIDADE: Codigo CID-10 no padrao oficial
    SELECT
        'Validade',
        'raw.prontuario',
        'CID-10 no padrao regex oficial',
        COUNT(*),
        SUM(CASE WHEN NOT REGEXP_MATCHES(cid_10, '^[A-Z][0-9]{2}(\.[0-9A-Z]{1,2})?$') THEN 1 ELSE 0 END)
    FROM raw.prontuario

    UNION ALL

    -- 3d. VALIDADE: Valor de faturamento > 0 e SIGTAP com 10 digitos
    SELECT
        'Validade',
        'raw.faturamento_sus',
        'Valor > 0 e codigo SIGTAP com 10 digitos',
        COUNT(*),
        SUM(CASE WHEN valor_procedimento <= 0 OR LENGTH(TRIM(codigo_sigtap)) <> 10 THEN 1 ELSE 0 END)
    FROM raw.faturamento_sus

    UNION ALL

    -- 4a. CONSISTENCIA: Integridade referencial (prontuarios orfaos sem recepcao)
    SELECT
        'Consistencia',
        'raw.prontuario',
        'Prontuario vinculado a atendimento na recepcao',
        COUNT(*),
        SUM(CASE WHEN r.id_atendimento IS NULL THEN 1 ELSE 0 END)
    FROM raw.prontuario p
    LEFT JOIN (SELECT DISTINCT id_atendimento FROM raw.recepcao) r
        ON p.id_atendimento = r.id_atendimento

    UNION ALL

    -- 4b. CONSISTENCIA: Coerencia temporal (alta >= consulta)
    SELECT
        'Consistencia',
        'raw.prontuario',
        'data_hora_alta >= data_hora_consulta',
        COUNT(*),
        SUM(CASE WHEN data_hora_alta < data_hora_consulta THEN 1 ELSE 0 END)
    FROM raw.prontuario

    UNION ALL

    -- 5. ACURACIA: Data de nascimento biologicamente plausivel
    SELECT
        'Acuracia',
        'raw.recepcao',
        'Data de nascimento plausivel (1906 a hoje)',
        COUNT(*),
        SUM(CASE WHEN data_nascimento > CURRENT_DATE OR data_nascimento < DATE '1906-01-01' THEN 1 ELSE 0 END)
    FROM raw.recepcao

    UNION ALL

    -- 6. TEMPESTIVIDADE: SLA de ingestao <= 24 horas
    SELECT
        'Tempestividade',
        'raw.recepcao',
        'Atraso de ingestao <= 24h (SLA)',
        COUNT(*),
        SUM(CASE WHEN EXTRACT(EPOCH FROM (criado_em - data_hora_chegada)) / 3600.0 > 24 THEN 1 ELSE 0 END)
    FROM raw.recepcao
)
SELECT
    dimensao,
    tabela,
    regra_avaliada,
    total_registros,
    qtd_falhas,
    ROUND(100.0 * (total_registros - qtd_falhas) / total_registros, 2) AS kqi_score_pct,
    CASE
        WHEN 100.0 * (total_registros - qtd_falhas) / total_registros >= 95.0 THEN 'DENTRO_SLA'
        ELSE 'FORA_SLA (<95%)'
    END AS status_sla
FROM profiling_unificado
ORDER BY kqi_score_pct ASC, dimensao;
