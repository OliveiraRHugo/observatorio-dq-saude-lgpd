{{
  config(
    materialized = 'incremental',
    unique_key = 'sk_atendimento',
    incremental_strategy = 'merge',
    on_schema_change = 'fail'
  )
}}

-- Camada Gold: consome o modelo ephemeral int_atendimento_integrado preservando Contrato de Dados (enforced) e LGPD
SELECT
    CAST(sk_atendimento AS VARCHAR) AS sk_atendimento,
    CAST(id_atendimento AS VARCHAR) AS id_atendimento,
    CAST(id_paciente AS VARCHAR) AS id_paciente,
    CAST(cpf_mascarado AS VARCHAR) AS cpf_mascarado,
    CAST(cns_hash AS VARCHAR) AS cns_hash,
    CAST(faixa_etaria AS VARCHAR) AS faixa_etaria,
    CAST(unidade_saude AS VARCHAR) AS unidade_saude,
    CAST(data_hora_chegada AS TIMESTAMP) AS data_hora_chegada,
    CAST(id_prontuario AS VARCHAR) AS id_prontuario,
    CAST(cid_10_grupo AS VARCHAR) AS cid_10_grupo,
    CAST(especialidade AS VARCHAR) AS especialidade,
    CAST(data_hora_consulta AS TIMESTAMP) AS data_hora_consulta,
    CAST(data_hora_alta AS TIMESTAMP) AS data_hora_alta,
    CAST(status_evolucao AS VARCHAR) AS status_evolucao,
    CAST(id_guia AS VARCHAR) AS id_guia,
    CAST(codigo_sigtap AS VARCHAR) AS codigo_sigtap,
    CAST(valor_procedimento AS DECIMAL(10,2)) AS valor_procedimento,
    CAST(tempo_espera_min AS DOUBLE) AS tempo_espera_min,
    CAST(tempo_consulta_min AS DOUBLE) AS tempo_consulta_min,
    CAST(CURRENT_TIMESTAMP AS TIMESTAMP) AS processado_em
FROM {{ ref('int_atendimento_integrado') }}
WHERE is_aprovado_gold
