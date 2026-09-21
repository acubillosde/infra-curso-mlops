-- Caso D (salud) -- capa CURATED.
-- Poblacion: infra/etl-raw-a-curated/salud.sql
--
-- Excluye nivel_socioeconomico y seguro_medico -- ver 01-schemas.sql.
-- edad y genero SI permanecen: son las variables "obvias" que el Acto
-- IV de caso-D-salud discute primero, mientras el mecanismo real de
-- sesgo (mediado por tiene_seguimiento_ambulatorio_programado) queda
-- oculto detras de una exclusion de gobierno que un estudiante
-- descubre solo si pregunta -- exactamente como en el caso.

CREATE TABLE IF NOT EXISTS curated_salud.egresos_features (
    paciente_id VARCHAR(20) PRIMARY KEY,
    edad INTEGER,
    genero VARCHAR(5),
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

COMMENT ON TABLE curated_salud.egresos_features IS
    'tiene_seguimiento_ambulatorio_programado SI esta en curated (es un '
    'predictor clinico legitimo -- ver Exhibit 3 de caso-D-salud) pese a '
    'ser el mecanismo del sesgo; lo que se excluye es la variable '
    'sensible que lo explica (nivel_socioeconomico/seguro_medico), no el '
    'predictor en si. Esta distincion es intencional -- ver '
    'infra/gobernanza-accesos.md.';
