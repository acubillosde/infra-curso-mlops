-- Caso B (retail) -- capa STAGING: las tres fuentes limpias, sin unir
-- todavia. Poblacion: infra/etl-raw-a-curated/retail.sql

CREATE TABLE IF NOT EXISTS staging_retail.interacciones (
    interaction_id VARCHAR(20) PRIMARY KEY,
    fecha DATE,
    user_id VARCHAR(20),
    segmento_usuario VARCHAR(20),
    product_id VARCHAR(20),
    categoria VARCHAR(30),
    evento VARCHAR(10),
    precio_final NUMERIC(10, 2),   -- nulos preservados para evento='view' (sin resolver)
    descuento_aplicado NUMERIC(5, 3),
    rating NUMERIC(3, 2)
);

CREATE TABLE IF NOT EXISTS staging_retail.catalogo_productos (
    product_id VARCHAR(20) PRIMARY KEY,
    categoria VARCHAR(30),          -- ya normalizada a minusculas
    precio_base NUMERIC(10, 2),
    rating_promedio_catalogo NUMERIC(3, 2)
);

CREATE TABLE IF NOT EXISTS staging_retail.catalogo_usuarios (
    user_id VARCHAR(20) PRIMARY KEY,
    segmento VARCHAR(20),           -- ya normalizado a minusculas
    ciudad VARCHAR(60)
);

COMMENT ON TABLE staging_retail.interacciones IS
    'Deduplicada por interaction_id, precio_final parseado a NUMERIC. '
    'Los nulos de precio_final en eventos view se preservan sin '
    'resolver -- decision de modelado, no de limpieza estructural.';
