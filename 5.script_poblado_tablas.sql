INSERT INTO personas (dni, nombre, apellidos, telefono, email, direccion, fecha_alta) VALUES
('12345678A', 'Laura', 'Gómez Navarro', '600111222', 'laura.gomez@vetreina.es', 'Av. de la Reina Mercedes 42, Sevilla', '2021-03-15'),
('23456789B', 'Carlos', 'Mendoza Ruiz', '600222333', 'carlos.mendoza@vetreina.es', 'C/ Bami 14, Sevilla', '2023-09-01'),
('34567890C', 'Elena', 'Sánchez Ortiz', '611333444', 'elena.sanchez@correo.es', 'C/ Virgen de Luján 18, Sevilla', '2024-01-10'),
('45678901D', 'Javier', 'Torres Molina', '622444555', 'javier.torres@correo.es', 'Av. de la Palmera 25, Sevilla', '2024-05-22'),
('56789012E', 'Marta', 'Delgado Pérez', '633555666', 'marta.delgado@correo.es', 'C/ Asunción 50, Sevilla', '2025-02-14');

-- Veterinarios (12345678A además es propietaria -> prueba de jerarquía solapada)
INSERT INTO veterinarios (dni, numero_colegiado, especialidad, fecha_contratacion) VALUES
('12345678A', 'SE-2841', 'Medicina Interna y Cirugía', '2021-03-15'),
('23456789B', 'SE-3109', 'Dermatología y Exóticos', '2023-09-01');

-- Propietarios
INSERT INTO propietarios (dni) VALUES
('34567890C'),
('45678901D'),
('56789012E'),
('12345678A');

INSERT INTO mascotas (nombre, especie, raza, sexo, color, fecha_nacimiento, microchip, esterilizada, estado, dni_propietario) VALUES
('Toby', 'PERRO', 'Golden Retriever', 'MACHO', 'Dorado', '2021-04-12', '981098104567891', TRUE, 'VIVA', '34567890C'),
('Luna', 'GATO', 'Común Europeo', 'HEMBRA', 'Atigrado', '2022-08-20', '981098104567892', TRUE, 'VIVA', '34567890C'),
('Kira', 'PERRO', 'Border Collie', 'HEMBRA', 'Blanco y negro', '2023-01-15', '981098104567893', FALSE, 'VIVA', '45678901D'),
('Tambor', 'CONEJO', 'Belier', 'MACHO', 'Canela', '2024-03-02', NULL, FALSE, 'VIVA', '56789012E'),
('Nala', 'GATO', 'Siamés', 'HEMBRA', 'Crema', '2020-11-10', '981098104567894', TRUE, 'VIVA', '12345678A');

INSERT INTO salas (nombre, tipo, estado) VALUES
('Consulta 1', 'CONSULTA', 'OPERATIVA'),
('Consulta 2', 'CONSULTA', 'OPERATIVA'),
('Consulta 3', 'CONSULTA', 'OPERATIVA'),
('Consulta 4', 'CONSULTA', 'FUERA_DE_SERVICIO'),
('Quirófano 1', 'QUIROFANO', 'OPERATIVA'),
('Zona de Pruebas 1', 'ZONA_PRUEBAS', 'OPERATIVA');

INSERT INTO medicamentos (codigo, nombre_comercial, principio_activo, requiere_receta, precio, stock_minimo) VALUES
('MED-001', 'Synulox 250 mg', 'Amoxicilina / Ácido clavulánico', TRUE, 18.50, 10),
('MED-002', 'Metacam 1.5 mg/ml', 'Meloxicam', TRUE, 24.90, 8),
('MED-003', 'Milbemax Perros', 'Milbemicina oxima / Prazicuantel', FALSE, 14.20, 15),
('MED-004', 'Otiderm Gotas', 'Polimixina B / Miconazol', TRUE, 16.75, 6);

INSERT INTO lotes (codigo_lote, fecha_caducidad, unidades_disponibles, id_medicamento) VALUES
('L2026-A1', DATE_ADD(CURRENT_DATE, INTERVAL 180 DAY), 25, 1),
('L2026-A2', DATE_ADD(CURRENT_DATE, INTERVAL 10 DAY), 4, 1),
('L2026-B1', DATE_ADD(CURRENT_DATE, INTERVAL 240 DAY), 12, 2),
('L2026-C1', DATE_ADD(CURRENT_DATE, INTERVAL 90 DAY), 6, 3),
('L2026-D1', DATE_ADD(CURRENT_DATE, INTERVAL 365 DAY), 15, 4);

INSERT INTO vacunas (nombre) VALUES
('Rabia Nobivac'),
('Polivalente Canina DHPPi'),
('Trivalente Felina FVRCP'),
('Mixomatosis y RHD');

INSERT INTO vacunas_especies (id_vacuna, especie) VALUES
(1, 'PERRO'), (1, 'GATO'), (1, 'HURON'),
(2, 'PERRO'),
(3, 'GATO'),
(4, 'CONEJO');

INSERT INTO vacunaciones (fecha_aplicacion, codigo_lote, fecha_caducidad_lote, fecha_proxima_dosis, id_mascota, id_vacuna, dni_veterinario) VALUES
(DATE_SUB(CURRENT_DATE, INTERVAL 350 DAY), 'VAC-R25', DATE_ADD(CURRENT_DATE, INTERVAL 60 DAY), DATE_ADD(CURRENT_DATE, INTERVAL 15 DAY), 1, 1, '12345678A'),
(DATE_SUB(CURRENT_DATE, INTERVAL 100 DAY), 'VAC-P25', DATE_ADD(CURRENT_DATE, INTERVAL 200 DAY), DATE_ADD(CURRENT_DATE, INTERVAL 265 DAY), 3, 2, '12345678A'),
(DATE_SUB(CURRENT_DATE, INTERVAL 355 DAY), 'VAC-F25', DATE_ADD(CURRENT_DATE, INTERVAL 50 DAY), DATE_ADD(CURRENT_DATE, INTERVAL 10 DAY), 2, 3, '23456789B'),
(DATE_SUB(CURRENT_DATE, INTERVAL 30 DAY), 'VAC-C26', DATE_ADD(CURRENT_DATE, INTERVAL 300 DAY), DATE_ADD(CURRENT_DATE, INTERVAL 150 DAY), 4, 4, '23456789B');

SET @proximo_lunes = DATE_ADD(CURRENT_DATE, INTERVAL ((9 - DAYOFWEEK(CURRENT_DATE)) % 7 + 7) DAY);
SET @proximo_domingo = DATE_ADD(@proximo_lunes, INTERVAL 6 DAY);

CALL sp_crear_cita(@proximo_lunes, '10:00:00', 30, 'CONSULTA', 'Revisión general anual', FALSE, 'PROGRAMADA', 1, '12345678A', 1);
CALL sp_crear_cita(@proximo_lunes, '10:30:00', 30, 'VACUNACION', 'Refuerzo anual rabia', FALSE, 'PROGRAMADA', 3, '12345678A', 1);
CALL sp_crear_cita(@proximo_lunes, '10:00:00', 45, 'CONSULTA', 'Control dermatológico', FALSE, 'PROGRAMADA', 4, '23456789B', 2);

-- Caso válido excepcional de RN05: cita pasada que es urgencia ya atendida
CALL sp_crear_cita(DATE_SUB(@proximo_lunes, INTERVAL 7 DAY), '11:00:00', 30, 'OTRO', 'Cura de urgencia por espiga', TRUE, 'ATENDIDA', 5, '23456789B', 6);

-- Registramos consulta clínica y tratamiento sobre la cita 1
CALL sp_registrar_consulta_y_tratamiento(
    1, 31.4, 38.5,
    'Picor leve en oído derecho',
    'Otitis externa leve',
    'Limpieza ótica en consulta y revisión en 10 días',
    4, '4 gotas cada 12 horas', 'Cada 12 horas',
    @proximo_lunes, DATE_ADD(@proximo_lunes, INTERVAL 7 DAY)
);

SELECT * FROM vw_agenda_citas;
SELECT * FROM vw_ficha_mascotas;
SELECT * FROM vw_historial_clinico;
SELECT * FROM vw_cartilla_vacunacion;
SELECT * FROM vw_inventario_medicamentos;

CALL sp_cursor_alertas_caducidad_lotes(30);
CALL sp_cursor_recordatorios_vacunas(30);
