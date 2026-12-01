# Glossário de Negócios e Papéis de Governança — Saúde / SUS

Este glossário padroniza o vocabulário utilizado entre as áreas de **Recepção**, **Assistência Clínica**, **Faturamento SUS** e **Engenharia/Dados**, garantindo uma fonte única de verdade (*Single Source of Truth — SSOT*) nos indicadores do observatório.

## 1. Papéis e Responsabilidades por Domínio

| Domínio de Dados | Tabelas Principais | Data Owner (Aprovador de Negócio) | Data Steward (Curador Técnico-Funcional) | Data Custodian (Infraestrutura) |
| :--- | :--- | :--- | :--- | :--- |
| **Recepção e Cadastro** | `raw.recepcao`, `stg_recepcao` | Coordenação de Recepção Hospitalar | Hugo Oliveira (Governança & DQ) | Engenharia de Dados |
| **Assistência Clínica** | `raw.prontuario`, `stg_prontuario` | Diretoria Clínica / Prontuário | Hugo Oliveira (Governança & DQ) | Engenharia de Dados |
| **Faturamento SUS** | `raw.faturamento_sus`, `stg_faturamento` | Gerência de Faturamento e Auditoria | Hugo Oliveira (Governança & DQ) | Engenharia de Dados |
| **Qualidade & Observabilidade** | `fct_atendimento_ouro`, `qrt_atendimento_quarentena`, `mart_dq_scorecard` | Comitê de Governança de Dados | Hugo Oliveira (Governança & DQ) | Engenharia de Dados |

## 2. Termos de Negócio (Saúde / SUS)

* **Atendimento (`id_atendimento`):** evento único que registra a passagem de um paciente pela unidade de saúde, desde o check-in na recepção até a alta clínica e o faturamento do procedimento. Chave primária de integração entre os três sistemas.
* **Cartão Nacional de Saúde — CNS (`cns_paciente`):** número de identificação único (15 dígitos) do usuário no Sistema Único de Saúde (SUS). Classificado como **Dado Pessoal (PII)**.
* **CID-10 (`cid_10`):** Classificação Estatística Internacional de Doenças e Problemas Relacionados com a Saúde (ex.: `H25.9`, `H40.1`). Por revelar condição de saúde do paciente, é classificado como **Dado Pessoal Sensível** ([LGPD](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm), Art. 5º, II).
* **Código SIGTAP (`codigo_sigtap`):** código padronizado da Tabela de Procedimentos, Medicamentos, Órteses, Próteses e Materiais Especiais do SUS usado para faturamento de guias.
* **Glosa Hospitalar:** recusa parcial ou total do pagamento de uma guia/procedimento faturado por divergência cadastral, clínica ou de regra contratual (ex.: CPF ausente, CID incompatível ou valor incorreto).
* **Tempo de Espera (KPI Assistencial):** intervalo em minutos entre a chegada registrada na recepção (`data_hora_chegada`) e o início efetivo da consulta médica (`data_hora_consulta`). Só é calculado sobre registros validados (sem inversão de horários).
* **Tempo de Consulta (KPI Assistencial):** intervalo em minutos entre `data_hora_consulta` e `data_hora_alta`. Exige consistência temporal (`data_hora_alta >= data_hora_consulta`).

## 3. Termos de Qualidade de Dados, QA e Governança

* **KQI (*Key Quality Indicator*):** métrica objetiva que mede a saúde dos dados que alimentam os KPIs de negócio (ex.: `% de atendimentos com CPF válido e dentro do SLA de 24h`).
* **DQ Score:** índice consolidado (0% a 100%) que resume a conformidade dos dados nas 6 dimensões de qualidade (Completude, Unicidade, Validade, Consistência, Acurácia e Tempestividade). Meta de SLA do projeto: **`>= 95%`**.
* **SLA de Tempestividade:** janela máxima aceitável entre o evento real (`data_hora_chegada`) e sua disponibilidade na camada analítica (`criado_em`). SLA definido: **até 24 horas** (alerta em 12h via `dbt freshness`).
* **Tabela de Quarentena (`qrt_atendimento_quarentena`):** repositório dedicado que isola registros reprovados em regras de qualidade, preservando o motivo da falha e o timestamp para auditoria e correção na origem sem contaminar o Power BI.
* **Idempotência:** propriedade do pipeline que garante que reprocessar a mesma carga múltiplas vezes produz exatamente o mesmo resultado na camada Gold, sem duplicar registros nem distorcer valores financeiros.
* **MTTD (*Mean Time to Detect*) e MTTR (*Mean Time to Resolve*):** tempo médio para detectar uma falha ou atraso no pipeline (MTTD) e tempo médio para corrigir e restaurar dados confiáveis (MTTR).
* **Dado Pessoal (PII) vs. Dado Pessoal Sensível (LGPD):** *Dado Pessoal* identifica ou torna identificável a pessoa natural (`nome`, `CPF`, `CNS`, `data_nascimento`); *Dado Pessoal Sensível* exige proteção reforçada por tratar de saúde (`CID-10`), sendo tratado sob a base legal de **Tutela da Saúde** (Art. 7º, VIII e Art. 11, II, f da [LGPD](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm)).
