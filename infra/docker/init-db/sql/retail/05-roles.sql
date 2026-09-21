-- Caso B (retail) -- roles de acceso.
-- Ver infra/gobernanza-accesos.md.

\getenv ds_password DATA_SCIENTIST_RETAIL_PASSWORD
\getenv dst_password DATA_STEWARD_RETAIL_PASSWORD

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_scientist_retail') THEN
        CREATE ROLE data_scientist_retail LOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_steward_retail') THEN
        CREATE ROLE data_steward_retail LOGIN;
    END IF;
END
$$;

ALTER ROLE data_scientist_retail WITH PASSWORD :'ds_password';
ALTER ROLE data_steward_retail WITH PASSWORD :'dst_password';

GRANT USAGE ON SCHEMA raw_retail, staging_retail, curated_retail TO data_steward_retail;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA raw_retail TO data_steward_retail;
-- Las tablas de raw_retail usan BIGSERIAL (id_registro); TRUNCATE ...
-- RESTART IDENTITY requiere privilegios sobre la secuencia asociada,
-- no solo sobre la tabla (GRANT ALL en tablas no cubre secuencias).
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA raw_retail TO data_steward_retail;
-- GRANT por si solo no basta para RESTART IDENTITY -- Postgres exige
-- ser DUENO de la secuencia, y una secuencia ligada a una columna
-- BIGSERIAL no puede cambiar de dueno de forma independiente: hay
-- que cambiar el dueno de la TABLA, y la secuencia sigue el cambio.
-- El data steward es quien corre el generador/ETL que hace ese
-- TRUNCATE, asi que tiene sentido que sea su dueno.
ALTER TABLE raw_retail.interacciones_src OWNER TO data_steward_retail;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA staging_retail TO data_steward_retail;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA curated_retail TO data_steward_retail;

-- Data scientist: lectura completa de curated (la unica tabla que
-- Featureform y los labs consumen por defecto) + staging completo (en
-- este caso no hay columna restringida -- no hay eje de sensibilidad
-- demografica en retail). SIN acceso a raw_retail.
GRANT USAGE ON SCHEMA curated_retail TO data_scientist_retail;
GRANT SELECT ON ALL TABLES IN SCHEMA curated_retail TO data_scientist_retail;

GRANT USAGE ON SCHEMA staging_retail TO data_scientist_retail;
GRANT SELECT ON ALL TABLES IN SCHEMA staging_retail TO data_scientist_retail;
