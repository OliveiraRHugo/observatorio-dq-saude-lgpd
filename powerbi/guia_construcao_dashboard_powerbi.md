# Guia de Construcao do Dashboard — Etapa 5 (Power BI Desktop)

## 1. Geracao e Importacao dos Dados
1. Rode o script de exportacao na raiz do projeto:
   ```bash
   uv run python powerbi/export_powerbi.py
   ```
2. No **Power BI Desktop**, clique em **Obter Dados -> Texto/CSV** e importe os 5 arquivos da pasta `powerbi/dados_exportados/` (delimitador `;` e codificacao `UTF-8`):
   - `fct_atendimento_ouro.csv`
   - `qrt_atendimento_quarentena.csv`
   - `mart_dq_scorecard.csv`
   - `snp_recepcao_scd2.csv`
   - `obs_elementary_test_results.csv`
3. Crie uma tabela de medidas (`_Medidas`) e cole as formulas do arquivo `powerbi/medidas_dax_dq_observabilidade.dax`.

## 2. Arquitetura Visual Recomendada (3 Paginas Executivas)

### Pagina 1 — Scorecard de Qualidade & SLA (6 Dimensoes DAMA-DMBOK)
- **Faixa superior (4 KPI Cards):** `KQI Score Medio (%)`, `Qtd Regras Fora do SLA`, `Taxa de Quarentena (%)`, `Valor Financeiro em Risco (R$)`.
- **Grafico de barras horizontais:** `dimensao` no eixo Y vs. `KQI Score Medio (%)` no eixo X, com **linha constante de meta em 95%** (destaque vermelho para `< 95%`, verde/azul para `>= 95%`).
- **Tabela gerencial:** `dimensao`, `tabela`, `regra_avaliada`, `qtd_falhas`, `kqi_score_pct`, `status_sla` com formatacao condicional.

### Pagina 2 — Quarentena, Data Stewardship & Impacto Financeiro
- **Grafico de barras:** `Valor Financeiro em Risco (R$)` e `Qtd Registros em Quarentena` agrupados por `data_owner_responsavel` (evidencia clara de ownership!).
- **Grafico de rosca/barras:** distribuicao por `motivo_quarentena`.
- **Tabela acionavel de triagem:** `id_atendimento`, `unidade_saude`, `motivo_quarentena`, `data_owner_responsavel`, `valor_em_risco` (pronta para o Data Steward enviar a lista de correcao a origem).

### Pagina 3 — Operacao Assistencial Certificada (Gold LGPD) & Observabilidade
- **Selo de Governanca/LGPD no topo:** `Cobertura LGPD CPF Mascarado (%)` (100%) + `Total Atendimentos Ouro` + `Tempo Medio Espera (min)` + `Receita SUS Validada (R$)`.
- **Visual assistencial:** volume de atendimentos e tempo medio de espera por `unidade_saude` e `especialidade`.
- **Bloco de Observabilidade (Elementary):** `Taxa de Aprovacao Testes (%)`, `Testes Aprovados (PASS)`, `Alertas de Qualidade (WARN)`, `Falhas Criticas (ERROR)` e tabela resumida dos testes com `status = warn` (mostrando que o pipeline monitora defeitos sem quebrar a camada Gold).

## 3. Evidencias para o Portfolio (Etapa 6)
- Salve o arquivo `.pbix` em `powerbi/observatorio_dq_saude_lgpd.pbix`.
- Salve 3 prints em alta resolucao das paginas em `docs/img/` (`pbi_pagina1_scorecard.png`, `pbi_pagina2_quarentena.png`, `pbi_pagina3_gold_observabilidade.png`) para embedar no `README.md` do GitHub.
