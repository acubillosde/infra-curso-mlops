-- Caso B (retail) -- capa RAW: tres tablas fuente sin unir.
-- Poblacion: datasets-sinteticos/recomendacion-retail/generar_dataset_recomendacion_retail.py

CREATE TABLE IF NOT EXISTS raw_retail.interacciones_src (
    id_registro BIGSERIAL PRIMARY KEY,
    interaction_id VARCHAR(20) NOT NULL,
    fecha DATE,
    user_id VARCHAR(20),
    segmento_usuario VARCHAR(20),
    product_id VARCHAR(20),
    categoria VARCHAR(30),
    evento VARCHAR(10),
    fld_015 VARCHAR(20),          -- legacy: precio_final (texto, separador decimal inconsistente)
    descuento_aplicado NUMERIC(5, 3),
    rating VARCHAR(10),           -- '', valor numerico como texto -- sin cambios de fondo
    lote_origen VARCHAR(40),
    fecha_carga_batch DATE
);

COMMENT ON COLUMN raw_retail.interacciones_src.fld_015 IS
    'Legacy: corresponde a precio_final. El sistema de e-commerce lo '
    'exporta con separador decimal inconsistente segun la region del '
    'servidor que genero el log (algunas filas usan coma, otras punto) '
    '-- ver infra/etl-raw-a-curated/retail.sql.';

CREATE INDEX IF NOT EXISTS idx_raw_retail_interaction ON raw_retail.interacciones_src (interaction_id);

CREATE TABLE IF NOT EXISTS raw_retail.catalogo_productos_src (
    product_id VARCHAR(20) PRIMARY KEY,
    categoria VARCHAR(30),        -- capitalizacion inconsistente ('Electronica' vs 'electronica')
    precio_base NUMERIC(10, 2),
    rating_promedio_catalogo NUMERIC(3, 2)
);

CREATE TABLE IF NOT EXISTS raw_retail.catalogo_usuarios_src (
    user_id VARCHAR(20) PRIMARY KEY,
    segmento VARCHAR(20),         -- capitalizacion inconsistente ('VIP'/'Vip'/'vip')
    ciudad VARCHAR(60)
);

COMMENT ON TABLE raw_retail.interacciones_src IS
    'Puede contener mas de una fila por interaction_id (recarga de lote '
    'sin resolver) y nulos no documentados en fld_015 para eventos de '
    'tipo view -- ver etapa staging.';
COMMENT ON COLUMN raw_retail.catalogo_usuarios_src.segmento IS
    'Mismo valor de negocio, escrito con capitalizacion distinta segun '
    'que sistema origino el registro -- normalizar en staging.';
