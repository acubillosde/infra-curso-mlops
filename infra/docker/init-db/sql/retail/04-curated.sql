-- Caso B (retail) -- capa CURATED: una sola tabla denormalizada, ya
-- unida (interacciones + catalogo de productos + catalogo de usuarios),
-- lista para feature engineering y para que Featureform la use como
-- offline store (ver 04-stack-tecnico/nivel2-feature-store).
--
-- A diferencia del Caso A, aqui la exclusion de columnas de raw/staging
-- NO es por sensibilidad demografica (retail no tiene ese eje en este
-- dataset) sino por METADATA DE INGESTION sin valor de modelado
-- (lote_origen, fecha_carga_batch, id_registro de raw_retail.interacciones_src
-- nunca llegan mas alla de staging). Ver infra/gobernanza-accesos.md.

CREATE TABLE IF NOT EXISTS curated_retail.interacciones_features (
    interaction_id VARCHAR(20) PRIMARY KEY,
    fecha DATE,
    user_id VARCHAR(20),
    segmento_usuario VARCHAR(20),
    product_id VARCHAR(20),
    categoria VARCHAR(30),
    evento VARCHAR(10),
    precio_final NUMERIC(10, 2),
    descuento_aplicado NUMERIC(5, 3),
    rating NUMERIC(3, 2),
    precio_base NUMERIC(10, 2),
    rating_promedio_catalogo NUMERIC(3, 2),
    ciudad VARCHAR(60)
);

COMMENT ON TABLE curated_retail.interacciones_features IS
    'Union de las tres fuentes de staging_retail. Es la unica tabla de '
    'este caso pensada para leerse denormalizada -- las otras capas '
    'reflejan la separacion real de los sistemas fuente.';
