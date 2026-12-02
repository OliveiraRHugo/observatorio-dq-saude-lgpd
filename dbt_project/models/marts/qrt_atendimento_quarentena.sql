-- Tabela de Quarentena: isola registros reprovados (incluindo prontuarios orfaos) para acao do Data Owner
WITH base_completa AS (
    SELECT
        COALESCE(r.id_atendimento, p.id_atendimento) AS id_atendimento,
        r.id_atendimento IS NULL AS is_orfao_recepcao,
        r.unidade_saude,
        r.is_cpf_valido,
        r.is_unidade_valida,
        r.is_nasc_valido,
        r.is_dentro_sla_24h,
        p.is_cid_valido,
        p.is_especialidade_valida,
        p.is_horario_consistente,
        COALESCE(f.is_valor_valido, TRUE) AS is_valor_valido,
        COALESCE(f.is_sigtap_valido, TRUE) AS is_sigtap_valido,
        COALESCE(f.valor_procedimento, 0.00) AS valor_procedimento
    FROM {{ ref('stg_recepcao') }} r
    FULL OUTER JOIN {{ ref('stg_prontuario') }} p
        ON r.id_atendimento = p.id_atendimento
    LEFT JOIN {{ ref('stg_faturamento') }} f
        ON COALESCE(r.id_atendimento, p.id_atendimento) = f.id_atendimento
)
SELECT
    id_atendimento,
    COALESCE(unidade_saude, 'NAO_IDENTIFICADA') AS unidade_saude,
    CASE
        WHEN is_orfao_recepcao THEN 'CONSISTENCIA: Prontuario orfao (sem registro na recepcao)'
        WHEN NOT is_valor_valido THEN 'VALIDADE: Valor de faturamento SUS <= 0'
        WHEN NOT is_sigtap_valido THEN 'VALIDADE: Codigo SIGTAP invalido (!= 10 digitos)'
        WHEN NOT is_horario_consistente THEN 'CONSISTENCIA: data_hora_alta anterior a data_hora_consulta'
        WHEN NOT is_cid_valido THEN 'VALIDADE: Codigo CID-10 fora do padrao oficial'
        WHEN NOT is_especialidade_valida THEN 'COMPLETUDE: Especialidade clinica ausente'
        WHEN NOT is_cpf_valido THEN 'COMPLETUDE/VALIDADE: CPF ausente ou invalido'
        WHEN NOT is_unidade_valida THEN 'VALIDADE: Unidade de saude fora do dominio oficial'
        WHEN NOT is_nasc_valido THEN 'ACURACIA: Data de nascimento biologicamente implausivel'
        WHEN NOT is_dentro_sla_24h THEN 'TEMPESTIVIDADE: Atraso de ingestao > 24h (fora do SLA)'
    END AS motivo_quarentena,
    CASE
        WHEN is_orfao_recepcao OR NOT is_cpf_valido OR NOT is_unidade_valida OR NOT is_nasc_valido OR NOT is_dentro_sla_24h
            THEN 'Coordenacao de Recepcao'
        WHEN NOT is_valor_valido OR NOT is_sigtap_valido
            THEN 'Gerencia de Faturamento SUS'
        ELSE 'Diretoria Clinica'
    END AS data_owner_responsavel,
    valor_procedimento AS valor_em_risco,
    'PENDENTE_CORRECAO_ORIGEM' AS status_incidente,
    CURRENT_TIMESTAMP AS detectado_em
FROM base_completa
WHERE is_orfao_recepcao
   OR NOT is_cpf_valido
   OR NOT is_unidade_valida
   OR NOT is_nasc_valido
   OR NOT is_dentro_sla_24h
   OR NOT is_cid_valido
   OR NOT is_especialidade_valida
   OR NOT is_horario_consistente
   OR NOT is_valor_valido
   OR NOT is_sigtap_valido
