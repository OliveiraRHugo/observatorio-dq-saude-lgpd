# Plano de Testes de Dados (QA), Gestão de Defeitos e Evidências de Homologação (UAT)

Este documento registra a **linha de base de Data Profiling** executada na **Etapa 2** sobre a camada `raw` (`data/saude.duckdb`: `64` linhas em `raw.recepcao`, `63` linhas em `raw.prontuario` e `56` linhas em `raw.faturamento_sus`) e o controle formal de defeitos encontrados antes da construção dos controles automatizados no dbt.

## 1. Critérios de Aceitação (SLA e Homologação)
- **Meta de KQI por regra:** `>= 95,00%` de conformidade.
- **Reconciliação Origem → Destino (Etapa 4):** `100%` dos atendimentos únicos da origem contabilizados entre `gold.fct_atendimento_ouro` e `gold.qrt_atendimento_quarentena` (diferença zero).
- **Idempotência (Etapa 3):** dupla execução do pipeline (`uv run dbt run`) mantendo contagem idêntica de linhas na camada Gold.
- **Conformidade LGPD:** zero exposição de `nome_paciente` ou `cpf_paciente` aberto na camada Gold.

## 2. Log de Defeitos Detectados no Data Profiling (Linha de Base — Etapa 2)

| ID Defeito | Tabela / Campo | Dimensão DQ | Qtd Falhas (Baseline) | Severidade | Causa Raiz Provável | Ação Planejada (Pipeline + Shift-Left) | Status |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- | :--- |
| `DQ-BUG-01` | `raw.recepcao.cpf_paciente` | Completude | 5 / 64 | Alto | Campo opcional ou permitindo espaços em branco na recepção | `severity: warn` + fallback cadastral + quarentena; tornar obrigatório na origem | Aberto |
| `DQ-BUG-02` | `raw.recepcao.id_atendimento` | Unicidade | 4 / 64 | Crítico | Falha de idempotência (retentativa de envio no sistema de check-in) | Deduplicação `ROW_NUMBER()` na Silver + carga incremental `merge` no dbt | Aberto |
| `DQ-BUG-03` | `raw.recepcao.cpf_paciente` | Validade | 4 / 64 | Alto | Ausência de validação de dígitos/máscara no front-end da recepção | `dbt_expectations` (tamanho = 11 + bloqueio de sequências repetidas) | Aberto |
| `DQ-BUG-04` | `raw.recepcao.unidade_saude` | Validade | 2 / 64 | Médio | Registro de ambiente de homologação (`Unidade Teste`) vazando para produção | Teste `accepted_values` + desvio para quarentena | Aberto |
| `DQ-BUG-05` | `raw.recepcao.data_nascimento` | Acurácia | 3 / 64 | Alto | Digitação incorreta sem validação de intervalo (`2030`, `2029`, `1890`) | Regra de plausibilidade (`1906` a `CURRENT_DATE`) + quarentena | Aberto |
| `DQ-BUG-06` | `raw.recepcao.criado_em` | Tempestividade | 4 / 64 | Alto | Atraso na rotina de extração/ingestão (> 24h após chegada do paciente) | Monitoramento `dbt source freshness` (warn 12h / error 24h) | Aberto |
| `DQ-BUG-07` | `raw.prontuario.cid_10` / `especialidade` | Validade / Completude | 3 CID + 2 Esp / 63 | Alto | Campo texto livre no prontuário eletrônico sem tabela de domínio | `dbt_expectations` regex CID-10 + lista suspensa na origem | Aberto |
| `DQ-BUG-08` | `raw.prontuario` (órfãos + alta < consulta) | Consistência | 3 órfãos + 3 invertidos / 63 | Crítico | *Late-arriving data* da recepção e dessincronia de relógio/digitação | `relationships` + `dbt_utils.expression_is_true` + quarentena reprocessável | Aberto |
| `DQ-BUG-09` | `raw.faturamento_sus` (valor <= 0 / SIGTAP) | Validade | 3 valores + 2 SIGTAP / 56 | Crítico | Guia digitada sem trava de valor positivo nem máscara SIGTAP (10 dígitos) | `dbt_expectations` (`min_value: 0.01`) + bloqueio de faturamento inválido | Aberto |

## 3. Evidências de Execução e Homologação (UAT)
- **Etapa 2 (Baseline Profiling):** *[Colar aqui o print da tabela gerada por `uv run python sql_qa_e_profiling/run_etapa2.py`]*
- **Etapa 3 (Idempotência):** *[Preencher após dupla execução do `uv run dbt run`]*
- **Etapa 4 (Reconciliação Origem → Destino + Elementary + dbt docs):** *[Preencher após `uv run dbt build` e `uv run edr report`]*
