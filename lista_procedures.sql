CREATE OR REPLACE PROCEDURE aplicar_desconto_sessao(
    p_sessao_id  INT,
    p_percentual NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status      VARCHAR;
    v_valor       NUMERIC;
    v_valor_final NUMERIC;
BEGIN
    SELECT status, valor
      INTO v_status, v_valor
      FROM sessoes
     WHERE id = p_sessao_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Sessão % não encontrada.', p_sessao_id;
    END IF;
    IF v_status <> 'agendada' THEN
        RAISE EXCEPTION 'Só é possível dar desconto em sessão agendada (status atual: %).', v_status;
    END IF;
    IF p_percentual IS NULL OR p_percentual < 1 OR p_percentual > 100 THEN
        RAISE EXCEPTION 'O percentual deve estar entre 1 e 100 (informado: %).', p_percentual;
    END IF;
    v_valor_final := ROUND(v_valor - (v_valor * p_percentual / 100), 2);
    IF v_valor_final < 50 THEN
        RAISE EXCEPTION 'Valor final (R$ %) ficaria abaixo do mínimo de R$ 50,00.', v_valor_final;
    END IF;
    UPDATE sessoes
       SET valor = v_valor_final
     WHERE id = p_sessao_id;
    RAISE NOTICE 'Desconto de % aplicado. Valor: R$ % -> R$ %', p_percentual || '%', v_valor, v_valor_final;
END;
$$;
CREATE OR REPLACE PROCEDURE cadastrar_sessao(
    p_paciente_id  INT,
    p_terapeuta_id INT,
    p_sala_id      INT,
    p_data_hora    TIMESTAMP,
    p_valor        NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pacientes WHERE id = p_paciente_id) THEN
        RAISE EXCEPTION 'Paciente % não encontrado.', p_paciente_id;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM terapeutas WHERE id = p_terapeuta_id) THEN
        RAISE EXCEPTION 'Terapeuta % não encontrado.', p_terapeuta_id;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM salas WHERE id = p_sala_id) THEN
        RAISE EXCEPTION 'Sala % não encontrada.', p_sala_id;
    END IF;
    IF p_data_hora IS NULL OR p_data_hora < NOW() THEN
        RAISE EXCEPTION 'A data/hora da sessão (%) não pode ser anterior ao momento atual.', p_data_hora;
    END IF;
    IF p_valor IS NULL OR p_valor <= 0 THEN
        RAISE EXCEPTION 'O valor da sessão deve ser maior que zero (informado: %).', p_valor;
    END IF;
    INSERT INTO sessoes (paciente_id, terapeuta_id, sala_id, data_hora, valor, status)
    VALUES (p_paciente_id, p_terapeuta_id, p_sala_id, p_data_hora, p_valor, 'agendada');
    RAISE NOTICE 'Sessão cadastrada com sucesso para o paciente % em %.', p_paciente_id, p_data_hora;
END;
$$;
CREATE OR REPLACE PROCEDURE trocar_convenio(
    p_paciente_id      INT,
    p_convenio_novo_id INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_convenio_atual INT;
BEGIN
    SELECT convenio_id
      INTO v_convenio_atual
      FROM pacientes
     WHERE id = p_paciente_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Paciente % não encontrado.', p_paciente_id;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM convenios WHERE id = p_convenio_novo_id) THEN
        RAISE EXCEPTION 'Convênio % não encontrado.', p_convenio_novo_id;
    END IF;
    IF v_convenio_atual IS NOT DISTINCT FROM p_convenio_novo_id THEN
        RAISE EXCEPTION 'O paciente % já está vinculado ao convênio %.', p_paciente_id, p_convenio_novo_id;
    END IF;
    UPDATE pacientes
       SET convenio_id = p_convenio_novo_id
     WHERE id = p_paciente_id;
    RAISE NOTICE 'Convênio do paciente % alterado de % para %.',
                 p_paciente_id, COALESCE(v_convenio_atual::TEXT, 'particular'), p_convenio_novo_id;
END;
$$;
