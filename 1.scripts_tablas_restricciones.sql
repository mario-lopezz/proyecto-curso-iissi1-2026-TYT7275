DROP TABLE IF EXISTS vacunaciones;
DROP TABLE IF EXISTS vacunas_especies;
DROP TABLE IF EXISTS vacunas;
DROP TABLE IF EXISTS tratamientos;
DROP TABLE IF EXISTS consultas_clinicas;
DROP TABLE IF EXISTS citas;
DROP TABLE IF EXISTS lotes;
DROP TABLE IF EXISTS medicamentos;
DROP TABLE IF EXISTS salas;
DROP TABLE IF EXISTS mascotas;
DROP TABLE IF EXISTS veterinarios;
DROP TABLE IF EXISTS propietarios;
DROP TABLE IF EXISTS personas;

CREATE TABLE personas (
    dni VARCHAR(15) NOT NULL,
    nombre VARCHAR(60) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    telefono VARCHAR(20) NOT NULL,
    email VARCHAR(120) NOT NULL,
    direccion VARCHAR(200) NOT NULL,
    fecha_alta DATE NOT NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT pk_personas PRIMARY KEY (dni),
    CONSTRAINT uq_personas_email UNIQUE (email),
    CONSTRAINT ck_personas_dni CHECK (CHAR_LENGTH(TRIM(dni)) >= 8),
    CONSTRAINT ck_personas_email CHECK (email LIKE '%_@_%._%')
);

CREATE TABLE propietarios (
    dni VARCHAR(15) NOT NULL,
    CONSTRAINT pk_propietarios PRIMARY KEY (dni),
    CONSTRAINT fk_propietarios_persona FOREIGN KEY (dni)
        REFERENCES personas (dni)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

CREATE TABLE veterinarios (
    dni VARCHAR(15) NOT NULL,
    numero_colegiado VARCHAR(20) NOT NULL,
    especialidad VARCHAR(80) NOT NULL DEFAULT 'Medicina General',
    fecha_contratacion DATE NOT NULL,
    CONSTRAINT pk_veterinarios PRIMARY KEY (dni),
    CONSTRAINT uq_veterinarios_colegiado UNIQUE (numero_colegiado),
    CONSTRAINT fk_veterinarios_persona FOREIGN KEY (dni)
        REFERENCES personas (dni)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

CREATE TABLE mascotas (
    id_mascota INT AUTO_INCREMENT,
    nombre VARCHAR(60) NOT NULL,
    especie VARCHAR(40) NOT NULL,
    raza VARCHAR(60) NOT NULL DEFAULT 'Mestizo',
    sexo ENUM('MACHO', 'HEMBRA') NOT NULL,
    color VARCHAR(40) NOT NULL,
    fecha_nacimiento DATE NOT NULL,
    microchip VARCHAR(20) NULL,
    esterilizada BOOLEAN NOT NULL DEFAULT FALSE,
    estado ENUM('VIVA', 'FALLECIDA') NOT NULL DEFAULT 'VIVA',
    fecha_fallecimiento DATE NULL,
    dni_propietario VARCHAR(15) NOT NULL,
    CONSTRAINT pk_mascotas PRIMARY KEY (id_mascota),
    CONSTRAINT uq_mascotas_microchip UNIQUE (microchip),
    CONSTRAINT fk_mascotas_propietario FOREIGN KEY (dni_propietario)
        REFERENCES propietarios (dni)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT ck_mascotas_fallecimiento CHECK (
        (estado = 'VIVA' AND fecha_fallecimiento IS NULL)
        OR (estado = 'FALLECIDA' AND fecha_fallecimiento IS NOT NULL AND fecha_fallecimiento >= fecha_nacimiento)
    )
);

CREATE TABLE salas (
    id_sala INT AUTO_INCREMENT,
    nombre VARCHAR(50) NOT NULL,
    tipo ENUM('CONSULTA', 'QUIROFANO', 'ZONA_PRUEBAS') NOT NULL,
    estado ENUM('OPERATIVA', 'FUERA_DE_SERVICIO') NOT NULL DEFAULT 'OPERATIVA',
    CONSTRAINT pk_salas PRIMARY KEY (id_sala),
    CONSTRAINT uq_salas_nombre UNIQUE (nombre)
) ;

CREATE TABLE citas (
    id_cita INT AUTO_INCREMENT,
    fecha DATE NOT NULL,
    hora_inicio TIME NOT NULL,
    duracion INT NOT NULL DEFAULT 30,
    tipo ENUM('CONSULTA', 'VACUNACION', 'CIRUGIA', 'OTRO') NOT NULL,
    motivo VARCHAR(255) NOT NULL,
    urgencia BOOLEAN NOT NULL DEFAULT FALSE,
    estado ENUM('PROGRAMADA', 'CANCELADA', 'NO_PRESENTADA', 'ATENDIDA') NOT NULL DEFAULT 'PROGRAMADA',
    id_mascota INT NOT NULL,
    dni_veterinario VARCHAR(15) NOT NULL,
    id_sala INT NOT NULL,
    CONSTRAINT pk_citas PRIMARY KEY (id_cita),
    CONSTRAINT fk_citas_mascota FOREIGN KEY (id_mascota)
        REFERENCES mascotas (id_mascota)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_citas_veterinario FOREIGN KEY (dni_veterinario)
        REFERENCES veterinarios (dni)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_citas_sala FOREIGN KEY (id_sala)
        REFERENCES salas (id_sala)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    -- R.N.04: Múltiplo de 15 min y acorde a tipo de cita
    CONSTRAINT ck_citas_duracion CHECK (
        duracion > 0
        AND MOD(duracion, 15) = 0
        AND (
            (tipo = 'VACUNACION' AND duracion BETWEEN 15 AND 30)
            OR (tipo = 'CONSULTA' AND duracion BETWEEN 15 AND 60)
            OR (tipo = 'CIRUGIA' AND duracion BETWEEN 60 AND 180)
            OR (tipo = 'OTRO' AND duracion BETWEEN 15 AND 120)
        )
    )
);

CREATE TABLE consultas_clinicas (
    id_consulta INT AUTO_INCREMENT,
    peso FLOAT NOT NULL,
    temperatura FLOAT NOT NULL,
    sintomas TEXT NOT NULL,
    diagnostico TEXT NOT NULL,
    observaciones TEXT NULL,
    id_cita INT NOT NULL,
    CONSTRAINT pk_consultas PRIMARY KEY (id_consulta),
    CONSTRAINT uq_consultas_cita UNIQUE (id_cita),
    CONSTRAINT fk_consultas_cita FOREIGN KEY (id_cita)
        REFERENCES citas (id_cita)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT ck_consultas_peso CHECK (peso > 0 AND peso <= 200.0),
    CONSTRAINT ck_consultas_temperatura CHECK (temperatura >= 34.0 AND temperatura <= 43.0)
);

CREATE TABLE medicamentos (
    id_medicamento INT AUTO_INCREMENT,
    codigo VARCHAR(25) NOT NULL,
    nombre_comercial VARCHAR(100) NOT NULL,
    principio_activo VARCHAR(100) NOT NULL,
    requiere_receta BOOLEAN NOT NULL DEFAULT FALSE,
    precio FLOAT NOT NULL,
    stock_minimo INT NOT NULL DEFAULT 5,
    CONSTRAINT pk_medicamentos PRIMARY KEY (id_medicamento),
    CONSTRAINT uq_medicamentos_codigo UNIQUE (codigo),
    CONSTRAINT ck_medicamentos_precio CHECK (precio >= 0),
    CONSTRAINT ck_medicamentos_stock_minimo CHECK (stock_minimo >= 0)
);

CREATE TABLE lotes (
    id_lote INT AUTO_INCREMENT,
    codigo_lote VARCHAR(30) NOT NULL,
    fecha_caducidad DATE NOT NULL,
    unidades_disponibles INT NOT NULL,
    id_medicamento INT NOT NULL,
    CONSTRAINT pk_lotes PRIMARY KEY (id_lote),
    CONSTRAINT uq_lotes_med_codigo UNIQUE (id_medicamento, codigo_lote),
    CONSTRAINT fk_lotes_medicamento FOREIGN KEY (id_medicamento)
        REFERENCES medicamentos (id_medicamento)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT ck_lotes_unidades CHECK (unidades_disponibles >= 0)
);

CREATE TABLE tratamientos (
    id_tratamiento INT AUTO_INCREMENT,
    dosis VARCHAR(80) NOT NULL,
    frecuencia VARCHAR(80) NOT NULL,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE NOT NULL,
    id_consulta INT NOT NULL,
    id_medicamento INT NOT NULL,
    CONSTRAINT pk_tratamientos PRIMARY KEY (id_tratamiento),
    CONSTRAINT fk_tratamientos_consulta FOREIGN KEY (id_consulta)
        REFERENCES consultas_clinicas (id_consulta)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_tratamientos_medicamento FOREIGN KEY (id_medicamento)
        REFERENCES medicamentos (id_medicamento)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT ck_tratamientos_fechas CHECK (fecha_fin >= fecha_inicio)
); 
  
CREATE TABLE vacunas (
    id_vacuna INT AUTO_INCREMENT,
    nombre VARCHAR(100) NOT NULL,
    CONSTRAINT pk_vacunas PRIMARY KEY (id_vacuna),
    CONSTRAINT uq_vacunas_nombre UNIQUE (nombre)
);

CREATE TABLE vacunas_especies (
    id_vacuna INT NOT NULL,
    especie VARCHAR(40) NOT NULL,
    CONSTRAINT pk_vacunas_especies PRIMARY KEY (id_vacuna, especie),
    CONSTRAINT fk_ve_vacuna FOREIGN KEY (id_vacuna)
        REFERENCES vacunas (id_vacuna)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

CREATE TABLE vacunaciones (
    id_vacunacion INT AUTO_INCREMENT,
    fecha_aplicacion DATE NOT NULL,
    codigo_lote VARCHAR(30) NOT NULL,
    fecha_caducidad_lote DATE NOT NULL,
    fecha_proxima_dosis DATE NOT NULL,
    id_mascota INT NOT NULL,
    id_vacuna INT NOT NULL,
    dni_veterinario VARCHAR(15) NOT NULL,
    CONSTRAINT pk_vacunaciones PRIMARY KEY (id_vacunacion),
    CONSTRAINT fk_vacunaciones_mascota FOREIGN KEY (id_mascota)
        REFERENCES mascotas (id_mascota)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_vacunaciones_vacuna FOREIGN KEY (id_vacuna)
        REFERENCES vacunas (id_vacuna)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_vacunaciones_veterinario FOREIGN KEY (dni_veterinario)
        REFERENCES veterinarios (dni)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT ck_vacunaciones_lote_no_caducado CHECK (fecha_caducidad_lote >= fecha_aplicacion),
    CONSTRAINT ck_vacunaciones_proxima CHECK (fecha_proxima_dosis > fecha_aplicacion)
);
