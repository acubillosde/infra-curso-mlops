-- Caso C (fintech/fraude) -- capa CURATED.
-- Poblacion: infra/etl-raw-a-curated/fintech.sql
--
-- Excluye es_cuenta_riesgo (fuga de informacion -- ver 01-schemas.sql y
-- 02-raw.sql) y las columnas de linaje de raw (lote_origen,
-- fecha_carga_batch, id_registro). El resto de columnas de negocio
-- se conserva integro: ninguna otra exclusion aplica en este caso.

CREATE TABLE IF NOT EXISTS curated_fintech.transacciones_features (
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
    limite_transaccion NUMERIC(12, 2),
    es_fraude INTEGER
);

COMMENT ON TABLE curated_fintech.transacciones_features IS
    'Une transacciones + catalogo de usuarios (limite_transaccion). '
    'es_cuenta_riesgo excluida deliberadamente -- ver comentario de '
    '01-schemas.sql sobre fuga de informacion.';
