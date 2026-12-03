# ADR-001: Uso de Tabela de Quarentena em vez de Exclusão (`DELETE`) para Registros Inválidos

* **Status:** Aceito
* **Data:** 2026-12-02
* **Responsável:** Hugo Oliveira (Governança e Qualidade de Dados)

## Contexto
Durante o *Data Profiling* da camada `raw` (Recepção, Prontuário e Faturamento SUS), identificamos 9 categorias de falhas (CPFs nulos/inválidos, prontuários órfãos, horários invertidos e guias com valor `<= 0`). Precisávamos definir como impedir que esses dados contaminassem os KPIs do Power BI sem comprometer a auditabilidade exigida pelo setor de saúde regulado.

## Decisão
Adotar o padrão **Quarantine Table (`gold.qrt_atendimento_quarentena`)**: registros reprovados em qualquer regra de qualidade não são deletados nem travam a operação com `ERROR` na Silver; eles são desviados automaticamente para uma tabela dedicada contendo `motivo_quarentena`, `data_owner_responsavel`, `valor_em_risco` e timestamp de detecção.

## Alternativas Consideradas
1. **Exclusão direta (`WHERE` / `DELETE`):** descartar silenciosamente registros ruins na Silver. *Rejeitada* porque destrói a trilha de auditoria, quebra a reconciliação origem-destino e esconde a causa raiz dos sistemas de origem.
2. **Bloqueio total (`severity: error` na Silver):** impedir a atualização da camada Gold diante de qualquer erro cadastral. *Rejeitada* porque um único CPF nulo na recepção paralisaria o acompanhamento gerencial do hospital inteiro.

## Consequências
* **Positivas:** 100% de reconciliação matemática (`Origem = Gold + Quarentena`), fila acionável para os *Data Owners* e visibilidade financeira das glosas evitadas.
* **Trade-offs:** exige monitoramento periódico da Quarentena no Power BI e ritos com os *Data Owners* para que os incidentes sejam de fato corrigidos na origem.
