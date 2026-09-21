-- Caso E (manufactura) -- roles de acceso.
-- Ver infra/gobernanza-accesos.md.

\getenv ds_password DATA_SCIENTIST_MANUFACTURA_PASSWORD
\getenv dst_password DATA_STEWARD_MANUFACTURA_PASSWORD

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_scientist_manufactura') THEN
        CREATE ROLE data_scientist_manufactura LOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_steward_manufactura') THEN
        CREATE ROLE data_steward_manufactura LOGIN;
    END IF;
END
$$;

ALTER ROLE data_scientist_manufactura WITH PASSWORD :'ds_password';
ALTER ROLE data_steward_manufactura WITH PASSWORD :'dst_password';

GRANT USAGE ON SCHEMA raw_manufactura, staging_manufactura, curated_manufactura TO data_steward_manufactura;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA raw_manufactura TO data_steward_manufactura;
-- Las tablas de raw_manufactura usan BIGSERIAL (id_registro); TRUNCATE ...
-- RESTART IDENTITY requiere privilegios sobre la secuencia asociada,
-- no solo sobre la tabla (GRANT ALL en tablas no cubre secuencias).
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA raw_manufactura TO data_steward_manufactura;
-- GRANT por si solo no basta para RESTART IDENTITY -- Postgres exige
-- ser DUENO de la secuencia, y una secuencia ligada a una columna
-- BIGSERIAL no puede cambiar de dueno de forma independiente: hay
-- que cambiar el dueno de la TABLA, y la secuencia sigue el cambio.
-- El data steward es quien corre el generador/ETL que hace ese
-- TRUNCATE, asi que tiene sentido que sea su dueno.
ALTER TABLE raw_manufactura.eventos_falla_src OWNER TO data_steward_manufactura;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA staging_manufactura TO data_steward_manufactura;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA curated_manufactura TO data_steward_manufactura;

-- Data scientist: lectura completa de ambas tablas curated (incluyendo
-- curated_manufactura.eventos_falla -- tipo_falla ahi SI es legitimo,
-- ver 04-curated.sql). SIN acceso a raw_manufactura ni al bucket de
-- MinIO directamente (solo a lo ya cargado y corregido en staging/curated).
GRANT USAGE ON SCHEMA curated_manufactura TO data_scientist_manufactura;
GRANT SELECT ON ALL TABLES IN SCHEMA curated_manufactura TO data_scientist_manufactura;

-- En staging, acceso a eventos_falla completo, pero a lecturas_sensores
-- SIN la columna tipo_falla (riesgo de fuga -- ver 01-schemas.sql). A
-- diferencia de banca/salud, esta restriccion NO tiene un procedimiento
-- de "solicitar acceso": es una regla de diseño de features, no una
-- decision de privacidad que se pueda levantar caso a caso.
GRANT USAGE ON SCHEMA staging_manufactura TO data_scientist_manufactura;
GRANT SELECT (
    ts, machine_id, tipo_maquina, linea_produccion, temperatura_c,
    vibracion_mm_s, presion_bar, rpm, horas_operacion_acumuladas, falla,
    horas_para_siguiente_falla
) ON staging_manufactura.lecturas_sensores TO data_scientist_manufactura;
GRANT SELECT ON staging_manufactura.eventos_falla TO data_scientist_manufactura;
