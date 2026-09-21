-- Caso C (fintech/fraude) -- capa STAGING.
-- Poblacion: infra/etl-raw-a-curated/fintech.sql

CREATE TABLE IF NOT EXISTS staging_fintech.transacciones (
    transaction_id VARCHAR(20) PRIMARY KEY,
    ts TIMESTAMP,
    user_id VARCHAR(20),
    monto NUMERIC(12, 2),
    canal VARCHAR(20),
    categoria_comercio VARCHAR(30),
    pais_residencia_usuario VARCHAR(5),
    pais_transaccion VARCHAR(5),
    pais_distinto_residencia INTEGER,
    antiguedad_cuenta_dias INTEGER,
    es_cuenta_riesgo INTEGER,     -- se preserva SOLO en staging, ver 01-schemas.sql
    es_fraude INTEGER
);

CREATE TABLE IF NOT EXISTS staging_fintech.catalogo_usuarios (
    user_id VARCHAR(20) PRIMARY KEY,
    pais_residencia VARCHAR(5),
    antiguedad_cuenta_dias INTEGER,
    limite_transaccion NUMERIC(12, 2),
    es_cuenta_riesgo BOOLEAN
);

COMMENT ON TABLE staging_fintech.transacciones IS
    'Deduplicada por transaction_id, timestamp parseado, monto '
    'convertido a NUMERIC. es_cuenta_riesgo SIGUE presente aqui a '
    'proposito -- staging es la capa de auditoria del steward, no la '
    'capa de modelado.';
