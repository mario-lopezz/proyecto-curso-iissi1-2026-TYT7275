DELIMITER //
DROP TRIGGER IF EXISTS trg_citas_before_insert //
CREATE TRIGGER trg_citas_before_insert
BEFORE INSERT ON citas
FOR EACH ROW
BEGIN
    DECLARE v_inicio_nuevo DATETIME;
    DECLARE v_fin_nuevo DATETIME;
    DECLARE v_dia_semana INT;
    DECLARE v_hora_fin TIME;
    DECLARE v_solape_vet INT DEFAULT 0;
    DECLARE v_solape_sala INT DEFAULT 0;

    SET v_inicio_nuevo = TIMESTAMP(NEW.fecha, NEW.hora_inicio);
    SET v_fin_nuevo = DATE_ADD(v_inicio_nuevo, INTERVAL NEW.duracion MINUTE);
    SET v_hora_fin = TIME(v_fin_nuevo);
    SET v_dia_semana = DAYOFWEEK(NEW.fecha);

IF v_inicio_nuevo < NOW() AND NOT (NEW.urgencia = TRUE AND NEW.estado = 'ATENDIDA') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN05 violada: No se permiten citas en el pasado salvo urgencia atendida.';
    END IF;

    IF v_dia_semana = 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN03 violada: La clínica permanece cerrada los domingos.';
    ELSEIF v_dia_semana BETWEEN 2 AND 6 THEN
        IF NEW.hora_inicio < '09:00:00' OR v_hora_fin > '21:00:00' OR DATE(v_fin_nuevo) <> NEW.fecha THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'RN03 violada: Horario laboral de lunes a viernes es de 09:00 a 21:00.';
        END IF;
    ELSEIF v_dia_semana = 7 THEN
        IF NEW.hora_inicio < '09:00:00' OR v_hora_fin > '14:00:00' OR DATE(v_fin_nuevo) <> NEW.fecha THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'RN03 violada: Horario laboral de sábados es de 09:00 a 14:00.';
        END IF;
    END IF;

    SELECT COUNT(*) INTO v_solape_vet
      FROM citas c
     WHERE c.dni_veterinario = NEW.dni_veterinario
       AND c.fecha = NEW.fecha
       AND c.estado IN ('PROGRAMADA', 'ATENDIDA')
       AND v_inicio_nuevo < DATE_ADD(TIMESTAMP(c.fecha, c.hora_inicio), INTERVAL c.duracion MINUTE)
       AND v_fin_nuevo > TIMESTAMP(c.fecha, c.hora_inicio);

    IF v_solape_vet > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN01 violada: Un veterinario no puede tener citas solapadas en horario.';
    END IF;

    SELECT COUNT(*) INTO v_solape_sala
      FROM citas c
     WHERE c.id_sala = NEW.id_sala
       AND c.fecha = NEW.fecha
       AND c.estado IN ('PROGRAMADA', 'ATENDIDA')
       AND v_inicio_nuevo < DATE_ADD(TIMESTAMP(c.fecha, c.hora_inicio), INTERVAL c.duracion MINUTE)
       AND v_fin_nuevo > TIMESTAMP(c.fecha, c.hora_inicio);

    IF v_solape_sala > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN02 violada: Una sala no puede albergar citas solapadas en horario.';
    END IF;
END //


DROP TRIGGER IF EXISTS trg_citas_before_update //
CREATE TRIGGER trg_citas_before_update
BEFORE UPDATE ON citas
FOR EACH ROW
BEGIN
    DECLARE v_inicio_nuevo DATETIME;
    DECLARE v_fin_nuevo DATETIME;
    DECLARE v_dia_semana INT;
    DECLARE v_hora_fin TIME;
    DECLARE v_solape_vet INT DEFAULT 0;
    DECLARE v_solape_sala INT DEFAULT 0;

    SET v_inicio_nuevo = TIMESTAMP(NEW.fecha, NEW.hora_inicio);
    SET v_fin_nuevo = DATE_ADD(v_inicio_nuevo, INTERVAL NEW.duracion MINUTE);
    SET v_hora_fin = TIME(v_fin_nuevo);
    SET v_dia_semana = DAYOFWEEK(NEW.fecha);

    IF (NEW.fecha <> OLD.fecha OR NEW.hora_inicio <> OLD.hora_inicio OR NEW.duracion <> OLD.duracion)
       AND v_inicio_nuevo < NOW()
       AND NOT (NEW.urgencia = TRUE AND NEW.estado = 'ATENDIDA') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN05 violada: No se permiten citas en el pasado salvo urgencia atendida.';
    END IF;

    IF NEW.estado IN ('PROGRAMADA', 'ATENDIDA') THEN
        IF v_dia_semana = 1 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'RN03 violada: La clínica permanece cerrada los domingos.';
        ELSEIF v_dia_semana BETWEEN 2 AND 6 THEN
            IF NEW.hora_inicio < '09:00:00' OR v_hora_fin > '21:00:00' OR DATE(v_fin_nuevo) <> NEW.fecha THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'RN03 violada: Horario laboral de lunes a viernes es de 09:00 a 21:00.';
            END IF;
        ELSEIF v_dia_semana = 7 THEN
            IF NEW.hora_inicio < '09:00:00' OR v_hora_fin > '14:00:00' OR DATE(v_fin_nuevo) <> NEW.fecha THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'RN03 violada: Horario laboral de sábados es de 09:00 a 14:00.';
            END IF;
        END IF;

        SELECT COUNT(*) INTO v_solape_vet
          FROM citas c
         WHERE c.id_cita <> OLD.id_cita
           AND c.dni_veterinario = NEW.dni_veterinario
           AND c.fecha = NEW.fecha
           AND c.estado IN ('PROGRAMADA', 'ATENDIDA')
           AND v_inicio_nuevo < DATE_ADD(TIMESTAMP(c.fecha, c.hora_inicio), INTERVAL c.duracion MINUTE)
           AND v_fin_nuevo > TIMESTAMP(c.fecha, c.hora_inicio);

        IF v_solape_vet > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'RN01 violada: Un veterinario no puede tener citas solapadas en horario.';
        END IF;

        SELECT COUNT(*) INTO v_solape_sala
          FROM citas c
         WHERE c.id_cita <> OLD.id_cita
           AND c.id_sala = NEW.id_sala
           AND c.fecha = NEW.fecha
           AND c.estado IN ('PROGRAMADA', 'ATENDIDA')
           AND v_inicio_nuevo < DATE_ADD(TIMESTAMP(c.fecha, c.hora_inicio), INTERVAL c.duracion MINUTE)
           AND v_fin_nuevo > TIMESTAMP(c.fecha, c.hora_inicio);

        IF v_solape_sala > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'RN02 violada: Una sala no puede albergar citas solapadas en horario.';
        END IF;
    END IF;
END //

DROP TRIGGER IF EXISTS trg_vacunaciones_before_insert //
CREATE TRIGGER trg_vacunaciones_before_insert
BEFORE INSERT ON vacunaciones
FOR EACH ROW
BEGIN
    DECLARE v_especie VARCHAR(40);
    DECLARE v_estado_mascota VARCHAR(20);
    DECLARE v_compatible INT DEFAULT 0;

    SELECT especie, estado
      INTO v_especie, v_estado_mascota
      FROM mascotas
     WHERE id_mascota = NEW.id_mascota;

    IF v_especie IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: La mascota indicada no existe.';
    END IF;

    IF v_estado_mascota = 'FALLECIDA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: No se puede vacunar a una mascota fallecida.';
    END IF;

    SELECT COUNT(*) INTO v_compatible
      FROM vacunas_especies
     WHERE id_vacuna = NEW.id_vacuna
       AND UPPER(TRIM(especie)) = UPPER(TRIM(v_especie));

    IF v_compatible = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RN06 violada: Especie de la mascota no permitida en la vacuna seleccionada.';
    END IF;
END //

DROP TRIGGER IF EXISTS trg_consultas_before_insert //
CREATE TRIGGER trg_consultas_before_insert
BEFORE INSERT ON consultas_clinicas
FOR EACH ROW
BEGIN
    DECLARE v_estado_cita VARCHAR(20);

    SELECT estado INTO v_estado_cita
      FROM citas
     WHERE id_cita = NEW.id_cita;

    IF v_estado_cita <> 'ATENDIDA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error de integridad: Solo se puede crear consulta clínica sobre una cita ATENDIDA.';
    END IF;
END //

DROP TRIGGER IF EXISTS trg_tratamientos_before_insert //
CREATE TRIGGER trg_tratamientos_before_insert
BEFORE INSERT ON tratamientos
FOR EACH ROW
BEGIN
    DECLARE v_fecha_cita DATE;
    DECLARE v_stock INT DEFAULT 0;

    SELECT c.fecha INTO v_fecha_cita
      FROM consultas_clinicas cc
      JOIN citas c ON cc.id_cita = c.id_cita
     WHERE cc.id_consulta = NEW.id_consulta;

    IF v_fecha_cita IS NOT NULL AND NEW.fecha_inicio < v_fecha_cita THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error de integridad: La fecha de inicio del tratamiento no puede ser anterior a la cita.';
    END IF;

    SET v_stock = fn_stock_disponible_medicamento(NEW.id_medicamento);
    IF v_stock <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error de stock: No hay unidades disponibles sin caducar del medicamento prescrito.';
    END IF;
END //

DROP TRIGGER IF EXISTS trg_mascotas_before_update //
CREATE TRIGGER trg_mascotas_before_update
BEFORE UPDATE ON mascotas
FOR EACH ROW
BEGIN
    IF OLD.estado = 'FALLECIDA' AND NEW.estado = 'VIVA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error de integridad: Una mascota fallecida no puede volver al estado VIVA.';
    END IF;

    IF OLD.esterilizada = TRUE AND NEW.esterilizada = FALSE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error de integridad: El estado de esterilización es irreversible.';
    END IF;
END //

DELIMITER ;
