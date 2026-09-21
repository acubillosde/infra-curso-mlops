-- Caso D (salud) -- capa RAW.
-- Poblacion: datasets-sinteticos/readmision-hospitalaria/generar_dataset_readmision.py

CREATE TABLE IF NOT EXISTS raw_salud.egresos_src (
    id_registro BIGSERIAL PRIMARY KEY,
    paciente_id VARCHAR(20) NOT NULL,
    fecha_alta DATE,
    edad INTEGER,
    genero VARCHAR(5),
    nivel_socioeconomico VARCHAR(10),
    seguro_medico VARCHAR(20),
    tipo_admision VARCHAR(20),
    especialidad_tratante VARCHAR(30),
    fld_011 INTEGER,              -- legacy: num_diagnosticos
    diabetes INTEGER,
    hipertension INTEGER,
    enfermedad_renal_cronica INTEGER,
    enfermedad_cardiaca INTEGER,
    num_medicamentos INTEGER,
    num_visitas_urgencias_12m INTEGER,
    num_hospitalizaciones_previas_12m INTEGER,
    tiene_cuidador_identificado INTEGER,
    seguimiento_texto VARCHAR(5),  -- legacy: tiene_seguimiento_ambulatorio_programado ('S'/'N' o '1'/'0')
    dias_hospitalizacion INTEGER,
    readmision_30_dias INTEGER,
    lote_origen VARCHAR(40),
    fecha_carga_batch DATE
);

COMMENT ON COLUMN raw_salud.egresos_src.fld_011 IS
    'Legacy: corresponde a num_diagnosticos.';
COMMENT ON COLUMN raw_salud.egresos_src.seguimiento_texto IS
    'Legacy: corresponde a tiene_seguimiento_ambulatorio_programado. '
    'Representado con dos convenciones mezcladas (S/N y 1/0) segun el '
    'modulo del sistema de historia clinica que origino el registro -- '
    'esta es, precisamente, la variable que el Acto IV/Exhibit 2 de '
    'caso-D-salud identifica como el mecanismo de sesgo real del caso.';

CREATE INDEX IF NOT EXISTS idx_raw_salud_paciente ON raw_salud.egresos_src (paciente_id);
