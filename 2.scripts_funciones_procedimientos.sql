DROP FUNCTION IF EXISTS fn_edad_mascota //
CREATE FUNCTION fn_edad_mascota(p_id_mascota INT)
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_fecha_nac DATE;
    DECLARE v_fecha_ref DATE;

    SELECT fecha_nacimiento, COALESCE(fecha_fallecimiento, CURRENT_DATE)
      INTO v_fecha_nac, v_fecha_ref
      FROM mascotas
     WHERE id_mascota = p_id_mascota;

    IF v_fecha_nac IS NULL THEN
        RETURN NULL;
    END IF;

    RETURN TIMESTAMPDIFF(YEAR, v_fecha_nac, v_fecha_ref);
END //

DROP FUNCTION IF EXISTS fn_stock_disponible_medicamento //
CREATE FUNCTION fn_stock_disponible_medicamento(p_id_medicamento INT)
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total INT DEFAULT 0;

    SELECT COALESCE(SUM(unidades_disponibles), 0)
      INTO v_total
      FROM lotes
     WHERE id_medicamento = p_id_medicamento
       AND fecha_caducidad >= CURRENT_DATE;

    RETURN v_total;
END //

DROP FUNCTION IF EXISTS fn_citas_veterinario_fecha //
CREATE FUNCTION fn_citas_veterinario_fecha(p_dni_veterinario VARCHAR(15), p_fecha DATE)
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total INT DEFAULT 0;

    SELECT COUNT(*)
      INTO v_total
      FROM citas
     WHERE dni_veterinario = p_dni_veterinario
       AND fecha = p_fecha
       AND estado = 'PROGRAMADA';

    RETURN v_total;
END //

DROP FUNCTION IF EXISTS fn_total_mascotas_propietario //
CREATE FUNCTION fn_total_mascotas_propietario(p_dni_propietario VARCHAR(15))
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total INT DEFAULT 0;

    SELECT COUNT(*)
      INTO v_total
      FROM mascotas
     WHERE dni_propietario = p_dni_propietario
       AND estado = 'VIVA';

    RETURN v_total;
END //

DROP FUNCTION IF EXISTS fn_coste_tratamientos_consulta //
CREATE FUNCTION fn_coste_tratamientos_consulta(p_id_consulta INT)
RETURNS FLOAT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_coste FLOAT DEFAULT 0;

    SELECT COALESCE(SUM(m.precio), 0)
      INTO v_coste
      FROM tratamientos t
      JOIN medicamentos m ON t.id_medicamento = m.id_medicamento
     WHERE t.id_consulta = p_id_consulta;

    RETURN ROUND(v_coste, 2);
END //

DROP FUNCTION IF EXISTS fn_vacunas_proximas_mascota //
CREATE FUNCTION fn_vacunas_proximas_mascota(p_id_mascota INT)
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_pendientes INT DEFAULT 0;

    SELECT COUNT(*)
      INTO v_pendientes
      FROM vacunaciones
     WHERE id_mascota = p_id_mascota
       AND fecha_proxima_dosis <= DATE_ADD(CURRENT_DATE, INTERVAL 30 DAY);

    RETURN v_pendientes;
END //

DROP PROCEDURE IF EXISTS sp_crear_cita //
CREATE PROCEDURE sp_crear_cita(
    IN p_fecha DATE,
    IN p_hora_inicio TIME,
    IN p_duracion INT,
    IN p_tipo ENUM('CONSULTA', 'VACUNACION', 'CIRUGIA', 'OTRO'),
    IN p_motivo VARCHAR(255),
    IN p_urgencia BOOLEAN,
    IN p_estado ENUM('PROGRAMADA', 'CANCELADA', 'NO_PRESENTADA', 'ATENDIDA'),
    IN p_id_mascota INT,
    IN p_dni_veterinario VARCHAR(15),
    IN p_id_sala INT
)
BEGIN
    DECLARE v_estado_mascota ENUM('VIVA', 'FALLECIDA');
    DECLARE v_estado_sala ENUM('OPERATIVA', 'FUERA_DE_SERVICIO');

    SELECT estado INTO v_estado_mascota FROM mascotas WHERE id_mascota = p_id_mascota;
    IF v_estado_mascota IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: La mascota indicada no existe.';
    ELSEIF v_estado_mascota = 'FALLECIDA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: No se puede programar una cita para una mascota fallecida.';
    END IF;

    SELECT estado INTO v_estado_sala FROM salas WHERE id_sala = p_id_sala;
    IF v_estado_sala IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: La sala indicada no existe.';
    ELSEIF v_estado_sala = 'FUERA_DE_SERVICIO' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: La sala seleccionada está fuera de servicio.';
    END IF;

    INSERT INTO citas (
        fecha, hora_inicio, duracion, tipo, motivo, urgencia, estado,
        id_mascota, dni_veterinario, id_sala
    ) VALUES (
        p_fecha, p_hora_inicio, p_duracion, p_tipo, p_motivo, p_urgencia,
        COALESCE(p_estado, 'PROGRAMADA'),
        p_id_mascota, p_dni_veterinario, p_id_sala
    );
END //

DROP PROCEDURE IF EXISTS sp_registrar_propietario_y_mascota //
CREATE PROCEDURE sp_registrar_propietario_y_mascota(
    IN p_dni VARCHAR(15),
    IN p_nombre_prop VARCHAR(60),
    IN p_apellidos_prop VARCHAR(100),
    IN p_telefono VARCHAR(20),
    IN p_email VARCHAR(120),
    IN p_direccion VARCHAR(200),
    IN p_nombre_mascota VARCHAR(60),
    IN p_especie VARCHAR(40),
    IN p_raza VARCHAR(60),
    IN p_sexo ENUM('MACHO', 'HEMBRA'),
    IN p_color VARCHAR(40),
    IN p_fecha_nacimiento DATE,
    IN p_microchip VARCHAR(20),
    IN p_esterilizada BOOLEAN
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM personas WHERE dni = p_dni) THEN
        INSERT INTO personas (dni, nombre, apellidos, telefono, email, direccion, fecha_alta)
        VALUES (p_dni, p_nombre_prop, p_apellidos_prop, p_telefono, p_email, p_direccion, CURRENT_DATE);
    END IF;

    IF NOT EXISTS (SELECT 1 FROM propietarios WHERE dni = p_dni) THEN
        INSERT INTO propietarios (dni) VALUES (p_dni);
    END IF;

    INSERT INTO mascotas (
        nombre, especie, raza, sexo, color, fecha_nacimiento,
        microchip, esterilizada, estado, dni_propietario
    ) VALUES (
        p_nombre_mascota, UPPER(TRIM(p_especie)), p_raza, p_sexo, p_color, p_fecha_nacimiento,
        NULLIF(TRIM(p_microchip), ''), p_esterilizada, 'VIVA', p_dni
    );

    COMMIT;
END //

DROP PROCEDURE IF EXISTS sp_registrar_consulta_y_tratamiento //
CREATE PROCEDURE sp_registrar_consulta_y_tratamiento(
    IN p_id_cita INT,
    IN p_peso FLOAT,
    IN p_temperatura FLOAT,
    IN p_sintomas TEXT,
    IN p_diagnostico TEXT,
    IN p_observaciones TEXT,
    IN p_id_medicamento INT,
    IN p_dosis VARCHAR(80),
    IN p_frecuencia VARCHAR(80),
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE
)
BEGIN
    DECLARE v_id_consulta INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM citas WHERE id_cita = p_id_cita) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: La cita asociada no existe.';
    END IF;

    UPDATE citas
       SET estado = 'ATENDIDA'
     WHERE id_cita = p_id_cita
       AND estado = 'PROGRAMADA';

    INSERT INTO consultas_clinicas (peso, temperatura, sintomas, diagnostico, observaciones, id_cita)
    VALUES (p_peso, p_temperatura, p_sintomas, p_diagnostico, p_observaciones, p_id_cita);

    SET v_id_consulta = LAST_INSERT_ID();

    IF p_id_medicamento IS NOT NULL THEN
        INSERT INTO tratamientos (
            dosis, frecuencia, fecha_inicio, fecha_fin, id_consulta, id_medicamento
        ) VALUES (
            p_dosis, p_frecuencia, p_fecha_inicio, p_fecha_fin, v_id_consulta, p_id_medicamento
        );
    END IF;

    COMMIT;
END //

DROP PROCEDURE IF EXISTS sp_registrar_vacunacion //
CREATE PROCEDURE sp_registrar_vacunacion(
    IN p_fecha_aplicacion DATE,
    IN p_codigo_lote VARCHAR(30),
    IN p_fecha_caducidad_lote DATE,
    IN p_fecha_proxima_dosis DATE,
    IN p_id_mascota INT,
    IN p_id_vacuna INT,
    IN p_dni_veterinario VARCHAR(15)
)
BEGIN
    INSERT INTO vacunaciones (
        fecha_aplicacion, codigo_lote, fecha_caducidad_lote, fecha_proxima_dosis,
        id_mascota, id_vacuna, dni_veterinario
    ) VALUES (
        p_fecha_aplicacion, p_codigo_lote, p_fecha_caducidad_lote, p_fecha_proxima_dosis,
        p_id_mascota, p_id_vacuna, p_dni_veterinario
    );
END //

DELIMITER ;
