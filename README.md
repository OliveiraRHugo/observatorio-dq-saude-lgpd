# Observatório de Qualidade Clínica, Observabilidade e LGPD

Pipeline analítico governado para o setor de saúde (SUS e saúde suplementar), criado para **evitar glosas no faturamento, proteger dados sensíveis de pacientes e garantir indicadores confiáveis** da recepção até o painel executivo.

> **Status do projeto:** Em desenvolvimento ativo · **Stack:** SQL, DuckDB, dbt Core (`dbt_utils`, `dbt_expectations`), Elementary OSS, Power BI e `uv`

## Quais problemas de negócio este projeto resolve?

Hospitais e clínicas integram diariamente três sistemas críticos que raramente conversam bem entre si: **Recepção**, **Prontuário Eletrônico** e **Faturamento SUS**. Quando dados chegam incompletos, duplicados ou sem controle, o prejuízo aparece rápido na operação e no caixa.

Este projeto ataca cinco dores reais de ponta a ponta:

1. **Glosas e perda de receita no faturamento SUS**
   * **A dor:** cadastros com CPF vazio ou inválido, atendimentos duplicados e valores negativos ou inconsistentes fazem guias serem rejeitadas no faturamento.
   * **A solução:** regras automatizadas identificam e isolam essas falhas *antes* do fechamento, protegendo a receita hospitalar.

2. **Indicadores distorcidos na tomada de decisão**
   * **A dor:** prontuários sem atendimento correspondente na recepção (órfãos), datas de nascimento impossíveis e horários invertidos (alta registrada antes da consulta) contaminam métricas essenciais como tempo médio de espera e produtividade médica.
   * **A solução:** a camada de tratamento padroniza e valida os registros, enquanto uma tabela de quarentena impede que dados quebrados cheguem ao Power BI.

3. **Risco jurídico e exposição de dados sensíveis (LGPD)**
   * **A dor:** dados de saúde (`CID-10`) e identificadores pessoais (`CPF`, `CNS`, `nome`) têm proteção rigorosa pela [LGPD — Lei nº 13.709/2018](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm) (Art. 5º, II e Art. 11) e não podem circular sem classificação nem mascaramento.
   * **A solução:** o projeto documenta a classificação de cada coluna, registra a base legal (*Tutela da Saúde*), define responsáveis (*Data Owners* e *Data Stewards*) e mascara identificadores na camada de consumo analítico.

4. **Falhas silenciosas nos pipelines de dados**
   * **A dor:** quando uma carga atrasa, chega com metade do volume normal ou tem uma coluna renomeada na origem sem aviso, a gestão só descobre o problema quando o dashboard já está quebrado.
   * **A solução:** a camada de observabilidade (`dbt freshness` + [Elementary OSS](https://docs.elementary-data.com/oss/oss-introduction)) monitora atrasos, volume e alterações de estrutura de forma proativa, reduzindo o tempo para detectar (**MTTD**) e resolver (**MTTR**) incidentes.

5. **Falta de confiança e retrabalho nas homologações**
   * **A dor:** divergências entre os números da origem e os relatórios finais geram discussões demoradas entre áreas de negócio e tecnologia.
   * **A solução:** reconciliação matemática origem → destino (contagem e valores), pipelines idempotentes (reprocessar nunca duplica dados) e caderno formal de evidências de testes de QA.

## Como a solução funciona

Os dados percorrem um fluxo governado em camadas:

1. **Documentação e Contrato (*Shift-Left*):** antes de escrever código, o projeto define o mapeamento origem-destino (*STTM*), a classificação LGPD e o glossário de negócios.
2. **Camada Bruta (`raw`) e Diagnóstico (*Data Profiling*):** armazena os dados originais e executa queries SQL medindo as 6 dimensões de qualidade (Completude, Unicidade, Validade, Consistência, Acurácia e Tempestividade).
3. **Camada Tratada (`silver`):** limpa formatos, remove duplicidades de forma determinística e aplica testes automatizados no [dbt Core](https://docs.getdbt.com/docs/build/data-tests).
4. **Camada Analítica (`gold`) + Quarentena:** dados aprovados seguem mascarados para o consumo executivo; registros com falhas vão para a tabela de quarentena com o motivo explícito para correção na origem.
5. **Observabilidade e Painel de KQIs:** acompanha a saúde dos pipelines, linhagem de dados e indicadores de qualidade (*KQIs*) no Power BI.

## Decisões de Arquitetura

Cada ferramenta e padrão foi escolhido pensando em simplicidade operacional, reprodutibilidade e boas práticas de mercado:

| Decisão | Escolha adotada | Por que esta escolha faz sentido |
| :--- | :--- | :--- |
| **Banco analítico** | **DuckDB (local)** | Custo zero, configuração imediata (um único arquivo `.duckdb`), SQL analítico moderno e integração nativa com dbt — mantendo o foco total em Qualidade, Observabilidade e Governança sem complexidade desnecessária de nuvem. |
| **Ambiente Python** | **`uv`** | Gera `pyproject.toml` e `uv.lock`, garantindo reprodutibilidade exata em qualquer máquina com um único comando (`uv sync`), além de gerenciar a versão do Python (3.12) de forma rápida e isolada. |
| **Transformação e Testes** | **dbt Core + `dbt_utils` + `dbt_expectations` + Elementary** | Substitui scripts isolados por SQL e YAML declarativos, entregando pipelines idempotentes, testes reutilizáveis de qualidade, documentação, linhagem automática e relatórios de observabilidade. |
| **Tratamento de Erros** | **Tabela de Quarentena (em vez de `DELETE`)** | Em ambientes regulados de saúde, apagar dados brutos destrói a trilha de auditoria. A quarentena protege os dashboards sem perder a evidência necessária para corrigir a causa raiz na origem. |
| **Ponto de Partida** | **STTM e Matriz LGPD antes do código** | Testes de qualidade só geram valor quando nascem de contratos claros com o negócio (o que é esperado, qual a severidade do erro e quem é o *Data Owner* responsável). |

## Estrutura do Repositório

```text
observatorio-dq-saude-lgpd/
├── docs/                 # STTM, matriz LGPD, glossário, arquitetura e evidências de QA
├── data/                 # Script de carga sintética (raw) e banco DuckDB local
├── sql_qa_e_profiling/   # Queries de Data Profiling (6 dimensões) e reconciliação
├── dbt_project/          # Modelos Silver/Gold/Quarentena, testes e observabilidade
└── powerbi/              # Medidas DAX e capturas do painel executivo de KQIs
```

## Como executar localmente

**Pré-requisitos:** Git e `uv` instalados.

```bash
# 1. Clone o repositório
git clone https://github.com/OliveiraRHugo/observatorio-dq-saude-lgpd.git
cd observatorio-dq-saude-lgpd

# 2. Recrie o ambiente exato do projeto
uv sync

# 3. Gere a base bruta (raw) no DuckDB
uv run python -c "import duckdb; con = duckdb.connect('data/saude.duckdb'); con.execute(open('data/seed_sintetico.sql', encoding='utf-8').read()); con.close()"

# 4. Execute os modelos, testes de qualidade e observabilidade
cd dbt_project
uv run dbt deps
uv run dbt build
```

## Evidências e Demonstração

*(Seção atualizada conforme a conclusão das etapas do projeto)*
- **Diagrama de Arquitetura:** `docs/arquitetura.png`
- **Relatório de Linhagem & Observabilidade:** `dbt docs` + Elementary OSS
- **Painel Executivo (Power BI):** `powerbi/`
- **Vídeo de apresentação técnica (3 min):** `[Em breve]`

## Autor

**Hugo Roberto de Oliveira** — Analista de Governança de Dados & Qualidade de Dados
[LinkedIn](https://www.linkedin.com/in/hugo-roberto-de-oliveira) · oliveira.r.hugo@outlook.com
