-- ETL raw_salud -> staging_salud -> curated_salud (Caso D)
-- Requiere el rol data_steward_salud.
-- Uso:
--   psql "postgresql://data_steward_salud:$DATA_STEWARD_SALUD_PASSWORD@localhost:5433/dw_curso_mlops" \
--       -f infra/etl-raw-a-curated/salud.sql

BEGIN;

-- =========================================================================
-- 1) raw_salud -> staging_salud
-- =========================================================================
-- a) Deduplicar por paciente_id (lote mas reciente).
-- b) Renombrar fld_011 -> num_diagnosticos.
-- c) Normalizar seguimiento_texto ('S'/'N' o '1'/'0') a 0/1 entero.
-- d) nivel_socioeconomico y seguro_medico SI se conservan aqui (ver
--    01-schemas.sql) -- la exclusion ocurre al pasar a curated.

TRUNCATE TABLE staging_salud.egresos;

INSERT INTO staging_salud.egresos (
    paciente_id, fecha_alta, edad, genero, nivel_socioeconomico, seguro_medico,
    tipo_admision, especialidad_tratante, num_diagnosticos, diabetes,
    hipertension, enfermedad_renal_cronica, enfermedad_cardiaca,
    num_medicamentos, num_visitas_urgencias_12m, num_hospitalizaciones_previas_12m,
    tiene_cuidador_identificado, tiene_seguimiento_ambulatorio_programado,
    dias_hospitalizacion, readmision_30_dias
)
SELECT DISTINCT ON (paciente_id)
    paciente_id,
    fecha_alta,
    edad,
    genero,
    nivel_socioeconomico,
    seguro_medico,
    tipo_admision,
    especialidad_tratante,
    fld_011 AS num_diagnosticos,
    diabetes,
    hipertension,
    enfermedad_renal_cronica,
    enfermedad_cardiaca,
    num_medicamentos,
    num_visitas_urgencias_12m,
    num_hospitalizaciones_previas_12m,
    tiene_cuidador_identificado,
    CASE
        WHEN upper(seguimiento_texto) IN ('S', '1') THEN 1
        WHEN upper(seguimiento_texto) IN ('N', '0') THEN 0
        ELSE NULL
    END AS tiene_seguimiento_ambulatorio_programado,
    dias_hospitalizacion,
    readmision_30_dias
FROM raw_salud.egresos_src
ORDER BY paciente_id, fecha_carga_batch DESC, id_registro DESC;

-- =========================================================================
-- 2) staging_salud -> curated_salud
-- =========================================================================
-- Excluye nivel_socioeconomico y seguro_medico (gobernanza -- ver
-- 01-schemas.sql y el Exhibit 2 de caso-D-salud) y fecha_alta (metadata
-- temporal sin valor de modelado adicional).

TRUNCATE TABLE curated_salud.egresos_features;

INSERT INTO curated_salud.egresos_features (
    paciente_id, edad, genero, tipo_admision, especialidad_tratante,
    num_diagnosticos, diabetes, hipertension, enfermedad_renal_cronica,
    enfermedad_cardiaca, num_medicamentos, num_visitas_urgencias_12m,
    num_hospitalizaciones_previas_12m, tiene_cuidador_identificado,
    tiene_seguimiento_ambulatorio_programado, dias_hospitalizacion,
    readmision_30_dias
)
SELECT
    paciente_id, edad, genero, tipo_admision, especialidad_tratante,
    num_diagnosticos, diabetes, hipertension, enfermedad_renal_cronica,
    enfermedad_cardiaca, num_medicamentos, num_visitas_urgencias_12m,
    num_hospitalizaciones_previas_12m, tiene_cuidador_identificado,
    tiene_seguimiento_ambulatorio_programado, dias_hospitalizacion,
    readmision_30_dias
FROM staging_salud.egresos;

COMMIT;

-- Reporte rapido de calidad
SELECT 'raw_salud.egresos_src' AS tabla, count(*) AS filas FROM raw_salud.egresos_src
UNION ALL
SELECT 'staging_salud.egresos (tras dedup)', count(*) FROM staging_salud.egresos
UNION ALL
SELECT 'curated_salud.egresos_features', count(*) FROM curated_salud.egresos_features;

SELECT count(*) FILTER (WHERE tiene_seguimiento_ambulatorio_programado IS NULL) AS seguimiento_no_parseado
FROM staging_salud.egresos;
