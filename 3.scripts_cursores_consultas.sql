DELIMITER //
CREATE OR REPLACE VIEW vw_agenda_citas AS
SELECT
    c.id_cita,
    c.fecha,
    c.hora_inicio,
    ADDTIME(c.hora_inicio, SEC_TO_TIME(c.duracion * 60)) AS hora_fin,
    c.duracion,
    c.tipo,
    c.urgencia,
    c.estado,
    m.nombre AS mascota,
    m.especie,
    CONCAT(pp.nombre, ' ', pp.apellidos) AS propietario,
    pp.telefono AS telefono_propietario,
    CONCAT(pv.nombre, ' ', pv.apellidos) AS veterinario,
    s.nombre AS sala
FROM citas c
JOIN mascotas m ON c.id_mascota = m.id_mascota
JOIN personas pp ON m.dni_propietario = pp.dni
JOIN personas pv ON c.dni_veterinario = pv.dni
JOIN salas s ON c.id_sala = s.id_sala
ORDER BY c.fecha, c.hora_inicio;

CREATE OR REPLACE VIEW vw_ficha_mascotas AS
SELECT
    m.id_mascota,
    m.nombre AS mascota,
    m.especie,
    m.raza,
    m.sexo,
    m.microchip,
    fn_edad_mascota(m.id_mascota) AS edad_anios,
    m.esterilizada,
    m.estado,
    p.dni AS dni_propietario,
    CONCAT(p.nombre, ' ', p.apellidos) AS propietario,
    p.telefono
FROM mascotas m
JOIN personas p ON m.dni_propietario = p.dni;

CREATE OR REPLACE VIEW vw_historial_clinico AS
SELECT
    m.id_mascota,
    m.nombre AS mascota,
    m.especie,
    c.fecha AS fecha_consulta,
    CONCAT(pv.nombre, ' ', pv.apellidos) AS veterinario,
    cc.peso,
    cc.temperatura,
    cc.sintomas,
    cc.diagnostico,
    cc.observaciones,
    t.id_tratamiento,
    med.nombre_comercial AS medicamento,
    t.dosis,
    t.frecuencia,
    t.fecha_inicio,
    t.fecha_fin
FROM consultas_clinicas cc
JOIN citas c ON cc.id_cita = c.id_cita
JOIN mascotas m ON c.id_mascota = m.id_mascota
JOIN personas pv ON c.dni_veterinario = pv.dni
LEFT JOIN tratamientos t ON cc.id_consulta = t.id_consulta
LEFT JOIN medicamentos med ON t.id_medicamento = med.id_medicamento
ORDER BY m.id_mascota, c.fecha DESC;

CREATE OR REPLACE VIEW vw_cartilla_vacunacion AS
SELECT
    vcn.id_vacunacion,
    m.id_mascota,
    m.nombre AS mascota,
    m.especie,
    CONCAT(pp.nombre, ' ', pp.apellidos) AS propietario,
    pp.telefono AS telefono_propietario,
    vac.nombre AS vacuna,
    vcn.fecha_aplicacion,
    vcn.codigo_lote,
    vcn.fecha_caducidad_lote,
    vcn.fecha_proxima_dosis,
    CONCAT(pv.nombre, ' ', pv.apellidos) AS veterinario
FROM vacunaciones vcn
JOIN mascotas m ON vcn.id_mascota = m.id_mascota
JOIN personas pp ON m.dni_propietario = pp.dni
JOIN vacunas vac ON vcn.id_vacuna = vac.id_vacuna
JOIN personas pv ON vcn.dni_veterinario = pv.dni
ORDER BY vcn.fecha_proxima_dosis ASC;

CREATE OR REPLACE VIEW vw_inventario_medicamentos AS
SELECT
    m.id_medicamento,
    m.codigo,
    m.nombre_comercial,
    m.principio_activo,
    m.requiere_receta,
    m.precio,
    m.stock_minimo,
    fn_stock_disponible_medicamento(m.id_medicamento) AS stock_disponible,
    CASE
        WHEN fn_stock_disponible_medicamento(m.id_medicamento) < m.stock_minimo THEN 'REPOSICION_URGENTE'
        ELSE 'OK'
    END AS estado_stock
FROM medicamentos m;

DROP PROCEDURE IF EXISTS sp_cursor_alertas_caducidad_lotes //
CREATE PROCEDURE sp_cursor_alertas_caducidad_lotes(IN p_dias INT)
BEGIN
    DECLARE v_fin INT DEFAULT FALSE;
    DECLARE v_codigo_med VARCHAR(25);
    DECLARE v_nombre_med VARCHAR(100);
    DECLARE v_codigo_lote VARCHAR(30);
    DECLARE v_caducidad DATE;
    DECLARE v_unidades INT;
    DECLARE v_dias_restantes INT;

    DECLARE cur_lotes CURSOR FOR
        SELECT m.codigo, m.nombre_comercial, l.codigo_lote, l.fecha_caducidad, l.unidades_disponibles
          FROM lotes l
          JOIN medicamentos m ON l.id_medicamento = m.id_medicamento
         WHERE l.unidades_disponibles > 0
           AND l.fecha_caducidad <= DATE_ADD(CURRENT_DATE, INTERVAL p_dias DAY)
         ORDER BY l.fecha_caducidad ASC;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = TRUE;

    DROP TEMPORARY TABLE IF EXISTS tmp_alertas_lotes;
    CREATE TEMPORARY TABLE tmp_alertas_lotes (
        codigo_medicamento VARCHAR(25),
        medicamento VARCHAR(100),
        lote VARCHAR(30),
        fecha_caducidad DATE,
        unidades INT,
        estado_alerta VARCHAR(40)
    );

    OPEN cur_lotes;

    bucle_lotes: LOOP
        FETCH cur_lotes INTO v_codigo_med, v_nombre_med, v_codigo_lote, v_caducidad, v_unidades;
        IF v_fin THEN
            LEAVE bucle_lotes;
        END IF;

        SET v_dias_restantes = DATEDIFF(v_caducidad, CURRENT_DATE);

        INSERT INTO tmp_alertas_lotes VALUES (
            v_codigo_med,
            v_nombre_med,
            v_codigo_lote,
            v_caducidad,
            v_unidades,
            CASE
                WHEN v_dias_restantes < 0 THEN 'CADUCADO - RETIRAR'
                WHEN v_dias_restantes <= 15 THEN 'CRITICO (<= 15 dias)'
                ELSE CONCAT('PROXIMO (', v_dias_restantes, ' dias)')
            END
        );
    END LOOP;

    CLOSE cur_lotes;

    SELECT * FROM tmp_alertas_lotes;
    DROP TEMPORARY TABLE IF EXISTS tmp_alertas_lotes;
END //

DROP PROCEDURE IF EXISTS sp_cursor_recordatorios_vacunas //
CREATE PROCEDURE sp_cursor_recordatorios_vacunas(IN p_dias INT)
BEGIN
    DECLARE v_fin INT DEFAULT FALSE;
    DECLARE v_mascota VARCHAR(60);
    DECLARE v_especie VARCHAR(40);
    DECLARE v_propietario VARCHAR(165);
    DECLARE v_telefono VARCHAR(20);
    DECLARE v_email VARCHAR(120);
    DECLARE v_vacuna VARCHAR(100);
    DECLARE v_fecha_prox DATE;

    DECLARE cur_vacunas CURSOR FOR
        SELECT m.nombre, m.especie,
               CONCAT(p.nombre, ' ', p.apellidos),
               p.telefono,
               p.email,
               vac.nombre,
               vcn.fecha_proxima_dosis
          FROM vacunaciones vcn
          JOIN mascotas m ON vcn.id_mascota = m.id_mascota
          JOIN propietarios pr ON m.dni_propietario = pr.dni
          JOIN personas p ON pr.dni = p.dni
          JOIN vacunas vac ON vcn.id_vacuna = vac.id_vacuna
         WHERE m.estado = 'VIVA'
           AND vcn.fecha_proxima_dosis BETWEEN CURRENT_DATE AND DATE_ADD(CURRENT_DATE, INTERVAL p_dias DAY)
         ORDER BY vcn.fecha_proxima_dosis ASC;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = TRUE;

    DROP TEMPORARY TABLE IF EXISTS tmp_recordatorios_vacunas;
    CREATE TEMPORARY TABLE tmp_recordatorios_vacunas (
        mascota VARCHAR(60),
        especie VARCHAR(40),
        propietario VARCHAR(165),
        telefono VARCHAR(20),
        email VARCHAR(120),
        vacuna VARCHAR(100),
        fecha_recordatorio DATE
    );

    OPEN cur_vacunas;

    bucle_vacunas: LOOP
        FETCH cur_vacunas INTO v_mascota, v_especie, v_propietario, v_telefono, v_email, v_vacuna, v_fecha_prox;
        IF v_fin THEN
            LEAVE bucle_vacunas;
        END IF;

        INSERT INTO tmp_recordatorios_vacunas VALUES (
            v_mascota, v_especie, v_propietario, v_telefono, v_email, v_vacuna, v_fecha_prox
        );
    END LOOP;

    CLOSE cur_vacunas;

    SELECT * FROM tmp_recordatorios_vacunas;
    DROP TEMPORARY TABLE IF EXISTS tmp_recordatorios_vacunas;
END //

DELIMITER ;
