-- ETL raw_fintech -> staging_fintech -> curated_fintech (Caso C)
-- Requiere el rol data_steward_fintech.
-- Uso:
--   psql "postgresql://data_steward_fintech:$DATA_STEWARD_FINTECH_PASSWORD@localhost:5433/dw_curso_mlops" \
--       -f infra/etl-raw-a-curated/fintech.sql

BEGIN;

-- =========================================================================
-- 1) raw_fintech -> staging_fintech
-- =========================================================================
-- a) Deduplicar por transaction_id (lote mas reciente).
-- b) Parsear ts_texto: dos formatos mixtos ('YYYY-MM-DD HH24:MI:SS' ISO
--    y 'DD-MM-YYYY HH24:MI:SS').
-- c) Parsear fld_003 (monto), texto con separador de miles inconsistente.
-- d) es_cuenta_riesgo SI se preserva en staging (ver 01-schemas.sql) --
--    a diferencia de banca/salud, aqui la restriccion de esta columna
--    ocurre en el salto a curated, no antes.

TRUNCATE TABLE staging_fintech.transacciones;

INSERT INTO staging_fintech.transacciones (
    transaction_id, ts, user_id, monto, canal, categoria_comercio,
    pais_residencia_usuario, pais_transaccion, pais_distinto_residencia,
    antiguedad_cuenta_dias, es_cuenta_riesgo, es_fraude
)
SELECT DISTINCT ON (transaction_id)
    transaction_id,
    CASE
        WHEN ts_texto ~ '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$'
            THEN ts_texto::timestamp
        WHEN ts_texto ~ '^\d{2}-\d{2}-\d{4} \d{2}:\d{2}:\d{2}$'
            THEN to_timestamp(ts_texto, 'DD-MM-YYYY HH24:MI:SS')
        ELSE NULL
    END AS ts,
    user_id,
    NULLIF(regexp_replace(fld_003, ',', '', 'g'), '')::numeric AS monto,
    canal,
    categoria_comercio,
    pais_residencia_usuario,
    pais_transaccion,
    pais_distinto_residencia,
    antiguedad_cuenta_dias,
    es_cuenta_riesgo,
    es_fraude
FROM raw_fintech.transacciones_src
ORDER BY transaction_id, fecha_carga_batch DESC, id_registro DESC;

-- Catalogo de usuarios: normalizar el booleano de dos convenciones
-- mixtas (True/False, 1/0) a un solo BOOLEAN.
TRUNCATE TABLE staging_fintech.catalogo_usuarios;
INSERT INTO staging_fintech.catalogo_usuarios (
    user_id, pais_residencia, antiguedad_cuenta_dias, limite_transaccion, es_cuenta_riesgo
)
SELECT
    user_id,
    pais_residencia,
    antiguedad_cuenta_dias,
    limite_transaccion,
    (lower(es_cuenta_riesgo_texto) IN ('true', '1')) AS es_cuenta_riesgo
FROM raw_fintech.catalogo_usuarios_src;

-- =========================================================================
-- 2) staging_fintech -> curated_fintech
-- =========================================================================
-- Excluye es_cuenta_riesgo (fuga de informacion, ver 01-schemas.sql) y
-- las columnas de linaje de raw. Incorpora limite_transaccion del
-- catalogo de usuarios como unica columna nueva de union.

TRUNCATE TABLE curated_fintech.transacciones_features;

INSERT INTO curated_fintech.transacciones_features (
    transaction_id, ts, user_id, monto, canal, categoria_comercio,
    pais_residencia_usuario, pais_transaccion, pais_distinto_residencia,
    antiguedad_cuenta_dias, limite_transaccion, es_fraude
)
SELECT
    t.transaction_id, t.ts, t.user_id, t.monto, t.canal, t.categoria_comercio,
    t.pais_residencia_usuario, t.pais_transaccion, t.pais_distinto_residencia,
    t.antiguedad_cuenta_dias, u.limite_transaccion, t.es_fraude
FROM staging_fintech.transacciones t
LEFT JOIN staging_fintech.catalogo_usuarios u ON u.user_id = t.user_id;

COMMIT;

-- Reporte rapido de calidad
SELECT 'raw_fintech.transacciones_src' AS tabla, count(*) AS filas FROM raw_fintech.transacciones_src
UNION ALL
SELECT 'staging_fintech.transacciones (tras dedup)', count(*) FROM staging_fintech.transacciones
UNION ALL
SELECT 'curated_fintech.transacciones_features', count(*) FROM curated_fintech.transacciones_features;

SELECT count(*) FILTER (WHERE ts IS NULL) AS timestamps_no_parseados
FROM staging_fintech.transacciones;
