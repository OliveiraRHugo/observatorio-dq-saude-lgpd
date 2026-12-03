{% snapshot snp_recepcao %}

{{
  config(
    target_schema = 'snapshots',
    unique_key = 'id_atendimento',
    strategy = 'timestamp',
    updated_at = 'criado_em'
  )
}}

-- SCD Tipo 2 nativo do dbt: preserva historico completo de mudancas cadastrais na recepcao
-- criando automaticamente dbt_valid_from e dbt_valid_to para auditoria regulatoria.
SELECT
    id_atendimento,
    id_paciente,
    unidade_saude,
    is_cpf_valido,
    is_unidade_valida,
    is_dentro_sla_24h,
    criado_em
FROM {{ ref('stg_recepcao') }}

{% endsnapshot %}
