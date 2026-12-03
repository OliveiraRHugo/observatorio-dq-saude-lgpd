# ADR-003: Adocao de CI/CD e Orquestracao Leve com GitHub Actions (Targets dev, pr e prod)

- **Status:** Aceito
- **Data:** 2026-12-03
- **Referencia Tecnica:** Workshop *Crie pipelines CI/CD com dbt e GitHub Actions* (Bruno Souza / Jornada de Dados) e *Data Quality Fundamentals* (Moses et al., 2022).

## Contexto
Rodar `dbt build` apenas na maquina local do analista cria tres riscos classicos de engenharia de dados:
1. Codigo com erro de SQL ou quebra de Data Contract chegando na branch `main` sem validacao automatica.
2. Conflito entre tabelas de desenvolvimento e tabelas de producao.
3. Ausencia de execucao periodica (orquestracao) e de historico auditavel de relatorios do Elementary.

## Decisao
Adotar **GitHub Actions** com separacao explicita de responsabilidades em dois workflows:
1. **CI (`.github/workflows/ci.yml`):** disparado em todo `pull_request` para `main`, executando `dbt debug` e `dbt build --target pr` em um schema efemero isolado (`pr_<numero>`).
2. **CD + Orquestracao (`.github/workflows/cd_orquestracao.yml`):** disparado em `push` para `main`, sob demanda (`workflow_dispatch`) e via agendamento (`cron: "0 9 * * 1-5"` — seg a sex as 06h BRT). Executa ingestao RAW, `dbt build --target prod`, `dbt docs generate` e `elementary report`, publicando `manifest.json` (base para Slim CI com `state:modified+ --defer`) e `elementary_report.html` como Artifacts.

## Alternativas Consideradas e Trade-offs
- **Apache Airflow / Prefect:** oferecem DAGs complexas, retries granulares e sensores de dependencias entre multiplos sistemas, porem exigem infraestrutura dedicada (Docker/servidor). Decidimos adota-los no **Projeto 2 (MDM Lakehouse)**, mantendo o Projeto 1 100% reprodutivel no tier gratuito do GitHub Actions.
- **Slim CI (`state:modified+ --defer`):** em DuckDB local/efemero no runner, rodar o projeto completo leva poucos segundos; deixamos o `manifest.json` versionado como Artifact e o comando Slim CI documentado para migracao imediata a BigQuery/Snowflake/Databricks.
