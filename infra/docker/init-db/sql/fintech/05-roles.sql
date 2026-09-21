-- Caso C (fintech/fraude) -- roles de acceso.
-- Ver infra/gobernanza-accesos.md.

\getenv ds_password DATA_SCIENTIST_FINTECH_PASSWORD
\getenv dst_password DATA_STEWARD_FINTECH_PASSWORD

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_scientist_fintech') THEN
        CREATE ROLE data_scientist_fintech LOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_steward_fintech') THEN
        CREATE ROLE data_steward_fintech LOGIN;
    END IF;
END
$$;

ALTER ROLE data_scientist_fintech WITH PASSWORD :'ds_password';
ALTER ROLE data_steward_fintech WITH PASSWORD :'dst_password';

GRANT USAGE ON SCHEMA raw_fintech, staging_fintech, curated_fintech TO data_steward_fintech;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA raw_fintech TO data_steward_fintech;
-- Las tablas de raw_fintech usan BIGSERIAL (id_registro); TRUNCATE ...
-- RESTART IDENTITY requiere privilegios sobre la secuencia asociada,
-- no solo sobre la tabla (GRANT ALL en tablas no cubre secuencias).
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA raw_fintech TO data_steward_fintech;
-- GRANT por si solo no basta para RESTART IDENTITY -- Postgres exige
-- ser DUENO de la secuencia, y una secuencia ligada a una columna
-- BIGSERIAL no puede cambiar de dueno de forma independiente: hay
-- que cambiar el dueno de la TABLA, y la secuencia sigue el cambio.
-- El data steward es quien corre el generador/ETL que hace ese
-- TRUNCATE, asi que tiene sentido que sea su dueno.
ALTER TABLE raw_fintech.transacciones_src OWNER TO data_steward_fintech;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA staging_fintech TO data_steward_fintech;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA curated_fintech TO data_steward_fintech;

-- Data scientist: lectura completa de curated. SIN acceso a raw_fintech.
GRANT USAGE ON SCHEMA curated_fintech TO data_scientist_fintech;
GRANT SELECT ON ALL TABLES IN SCHEMA curated_fintech TO data_scientist_fintech;

-- En staging, acceso a todas las columnas EXCEPTO es_cuenta_riesgo (la
-- variable de fuga -- ver 01-schemas.sql). El acceso a esa columna
-- especifica solo se otorga para auditorias explicitas del steward
-- sobre como se genero/valido el fraude sintetico, nunca para
-- entrenamiento de modelos -- ver infra/gobernanza-accesos.md.
GRANT USAGE ON SCHEMA staging_fintech TO data_scientist_fintech;
GRANT SELECT (
    transaction_id, ts, user_id, monto, canal, categoria_comercio,
    pais_residencia_usuario, pais_transaccion, pais_distinto_residencia,
    antiguedad_cuenta_dias, es_fraude
) ON staging_fintech.transacciones TO data_scientist_fintech;
GRANT SELECT (user_id, pais_residencia, antiguedad_cuenta_dias, limite_transaccion)
    ON staging_fintech.catalogo_usuarios TO data_scientist_fintech;
