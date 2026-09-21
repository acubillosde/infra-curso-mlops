-- Caso D (salud) -- capa STAGING.
-- Poblacion: infra/etl-raw-a-curated/salud.sql

CREATE TABLE IF NOT EXISTS staging_salud.egresos (
    paciente_id VARCHAR(20) PRIMARY KEY,
    fecha_alta DATE,
    edad INTEGER,
    genero VARCHAR(5),
    nivel_socioeconomico VARCHAR(10),   -- se preserva SOLO en staging, ver 01-schemas.sql
    seguro_medico VARCHAR(20),          -- idem
    tipo_admision VARCHAR(20),
    especialidad_tratante VARCHAR(30),
    num_diagnosticos INTEGER,
    diabetes INTEGER,
    hipertension INTEGER,
    enfermedad_renal_cronica INTEGER,
    enfermedad_cardiaca INTEGER,
    num_medicamentos INTEGER,
    num_visitas_urgencias_12m INTEGER,
    num_hospitalizaciones_previas_12m INTEGER,
    tiene_cuidador_identificado INTEGER,
    tiene_seguimiento_ambulatorio_programado INTEGER,
    dias_hospitalizacion INTEGER,
    readmision_30_dias INTEGER
);

COMMENT ON TABLE staging_salud.egresos IS
    'Deduplicada por paciente_id, tiene_seguimiento_ambulatorio_programado '
    'normalizado a 0/1. nivel_socioeconomico y seguro_medico SIGUEN '
    'presentes aqui a proposito -- staging es la capa de auditoria del '
    'steward (y de quien tenga acceso aprobado), no la capa de modelado '
    'por defecto.';
