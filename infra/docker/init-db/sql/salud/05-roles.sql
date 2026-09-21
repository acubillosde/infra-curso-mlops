-- Caso D (salud) -- roles de acceso.
-- Ver infra/gobernanza-accesos.md.

\getenv ds_password DATA_SCIENTIST_SALUD_PASSWORD
\getenv dst_password DATA_STEWARD_SALUD_PASSWORD

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_scientist_salud') THEN
        CREATE ROLE data_scientist_salud LOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_steward_salud') THEN
        CREATE ROLE data_steward_salud LOGIN;
    END IF;
END
$$;

ALTER ROLE data_scientist_salud WITH PASSWORD :'ds_password';
ALTER ROLE data_steward_salud WITH PASSWORD :'dst_password';

GRANT USAGE ON SCHEMA raw_salud, staging_salud, curated_salud TO data_steward_salud;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA raw_salud TO data_steward_salud;
-- Las tablas de raw_salud usan BIGSERIAL (id_registro); TRUNCATE ...
-- RESTART IDENTITY requiere privilegios sobre la secuencia asociada,
-- no solo sobre la tabla (GRANT ALL en tablas no cubre secuencias).
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA raw_salud TO data_steward_salud;
-- GRANT por si solo no basta para RESTART IDENTITY -- Postgres exige
-- ser DUENO de la secuencia, y una secuencia ligada a una columna
-- BIGSERIAL no puede cambiar de dueno de forma independiente: hay
-- que cambiar el dueno de la TABLA, y la secuencia sigue el cambio.
-- El data steward es quien corre el generador/ETL que hace ese
-- TRUNCATE, asi que tiene sentido que sea su dueno.
ALTER TABLE raw_salud.egresos_src OWNER TO data_steward_salud;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA staging_salud TO data_steward_salud;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA curated_salud TO data_steward_salud;

-- Data scientist: lectura completa de curated. SIN acceso a raw_salud.
GRANT USAGE ON SCHEMA curated_salud TO data_scientist_salud;
GRANT SELECT ON ALL TABLES IN SCHEMA curated_salud TO data_scientist_salud;

-- En staging, acceso a todas las columnas EXCEPTO nivel_socioeconomico y
-- seguro_medico -- ver 01-schemas.sql. Ampliar este acceso requiere
-- aprobacion del Comite de Etica/Calidad simulado (ver el RACI de
-- caso-D-salud y el procedimiento en infra/gobernanza-accesos.md).
GRANT USAGE ON SCHEMA staging_salud TO data_scientist_salud;
GRANT SELECT (
    paciente_id, fecha_alta, edad, genero, tipo_admision, especialidad_tratante,
    num_diagnosticos, diabetes, hipertension, enfermedad_renal_cronica,
    enfermedad_cardiaca, num_medicamentos, num_visitas_urgencias_12m,
    num_hospitalizaciones_previas_12m, tiene_cuidador_identificado,
    tiene_seguimiento_ambulatorio_programado, dias_hospitalizacion,
    readmision_30_dias
) ON staging_salud.egresos TO data_scientist_salud;
