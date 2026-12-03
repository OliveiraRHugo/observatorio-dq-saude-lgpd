# ADR-002: Aplicação de Data Contract (`enforced: true`) Restrita à Camada Gold

* **Status:** Aceito
* **Data:** 2026-12-02
* **Responsável:** Hugo Oliveira (Governança e Qualidade de Dados)

## Contexto
Alterações inesperadas de colunas ou tipos de dados (*Schema Drift*) quebram painéis executivos e induzem agentes de IA a erro. O dbt Core oferece **Model Contracts (`contract: enforced: true`)**, que validam nomes, tipos exatos (`data_type`) e constraints (`not_null`) no momento da criação da tabela.

## Decisão
Ativar `contract: enforced: true` **exclusivamente na camada pública Gold (`gold.fct_atendimento_ouro`)**, combinando com `on_schema_change: 'fail'` e monitoramento contínuo via `elementary.schema_changes`. A camada Silver permanece flexível (sem contrato rígido), usando testes de severidade `warn`.

## Alternativas Consideradas
1. **Contratos rígidos em todas as camadas (Silver + Gold):** *Rejeitada* por gerar alto atrito de manutenção em views intermediárias e quebrar cargas antes que a Quarentena pudesse registrar o desvio.
2. **Apenas testes pós-execução (sem contrato):** *Rejeitada* na Gold porque testes convencionais rodam *depois* que a tabela já foi gravada no banco, permitindo janelas de exposição de schema quebrado.

## Consequências
* **Positivas:** interface estável e previsível para o Power BI e futuros agentes de IA, com bloqueio preventivo contra *Schema Drift*.
* **Trade-offs:** qualquer evolução legítima de coluna na Gold exige atualização explícita no `models/marts/schema.yml` e execução com `--full-refresh` quando houver mudança estrutural.
