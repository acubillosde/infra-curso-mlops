-- ETL raw_retail -> staging_retail -> curated_retail (Caso B)
-- Requiere el rol data_steward_retail.
-- Uso:
--   psql "postgresql://data_steward_retail:$DATA_STEWARD_RETAIL_PASSWORD@localhost:5433/dw_curso_mlops" \
--       -f infra/etl-raw-a-curated/retail.sql

BEGIN;

-- =========================================================================
-- 1) raw_retail -> staging_retail (las tres fuentes, cada una por separado)
-- =========================================================================

-- 1a) interacciones: deduplicar por interaction_id (quedarse con el lote
--     mas reciente) y parsear fld_015 (precio_final), que llega con
--     separador decimal inconsistente (coma o punto).
TRUNCATE TABLE staging_retail.interacciones;

INSERT INTO staging_retail.interacciones (
    interaction_id, fecha, user_id, segmento_usuario, product_id,
    categoria, evento, precio_final, descuento_aplicado, rating
)
SELECT DISTINCT ON (interaction_id)
    interaction_id,
    fecha,
    user_id,
    lower(segmento_usuario) AS segmento_usuario,
    product_id,
    lower(trim(categoria)) AS categoria,
    evento,
    NULLIF(replace(fld_015, ',', '.'), '')::numeric AS precio_final,
    descuento_aplicado,
    NULLIF(rating, '')::numeric AS rating
FROM raw_retail.interacciones_src
ORDER BY interaction_id, fecha_carga_batch DESC, id_registro DESC;

-- 1b) catalogo de productos: normalizar capitalizacion de categoria.
TRUNCATE TABLE staging_retail.catalogo_productos;
INSERT INTO staging_retail.catalogo_productos (product_id, categoria, precio_base, rating_promedio_catalogo)
SELECT product_id, lower(trim(categoria)), precio_base, rating_promedio_catalogo
FROM raw_retail.catalogo_productos_src;

-- 1c) catalogo de usuarios: normalizar capitalizacion de segmento.
TRUNCATE TABLE staging_retail.catalogo_usuarios;
INSERT INTO staging_retail.catalogo_usuarios (user_id, segmento, ciudad)
SELECT user_id, lower(trim(segmento)), ciudad
FROM raw_retail.catalogo_usuarios_src;

-- =========================================================================
-- 2) staging_retail -> curated_retail (union de las tres fuentes)
-- =========================================================================
-- Decision de gobierno: se excluyen columnas de linaje/ingestion de
-- raw_retail (lote_origen, fecha_carga_batch, id_registro) -- nunca
-- tuvieron valor de negocio, solo trazabilidad de la carga. No hay
-- exclusion por sensibilidad demografica en este caso (a diferencia de
-- banca/salud) -- ver infra/gobernanza-accesos.md.

TRUNCATE TABLE curated_retail.interacciones_features;

INSERT INTO curated_retail.interacciones_features (
    interaction_id, fecha, user_id, segmento_usuario, product_id,
    categoria, evento, precio_final, descuento_aplicado, rating,
    precio_base, rating_promedio_catalogo, ciudad
)
SELECT
    i.interaction_id, i.fecha, i.user_id, i.segmento_usuario, i.product_id,
    i.categoria, i.evento, i.precio_final, i.descuento_aplicado, i.rating,
    p.precio_base, p.rating_promedio_catalogo, u.ciudad
FROM staging_retail.interacciones i
LEFT JOIN staging_retail.catalogo_productos p ON p.product_id = i.product_id
LEFT JOIN staging_retail.catalogo_usuarios u ON u.user_id = i.user_id;

COMMIT;

-- Reporte rapido de calidad
SELECT 'raw_retail.interacciones_src' AS tabla, count(*) AS filas FROM raw_retail.interacciones_src
UNION ALL
SELECT 'staging_retail.interacciones (tras dedup)', count(*) FROM staging_retail.interacciones
UNION ALL
SELECT 'curated_retail.interacciones_features', count(*) FROM curated_retail.interacciones_features;

SELECT
    count(*) FILTER (WHERE precio_final IS NULL AND evento = 'view') AS nulos_precio_en_views
FROM staging_retail.interacciones;
