-- Caso E (manufactura) -- capa RAW (solo lo estructurado; las lecturas
-- de sensores viven en MinIO -- ver 01-schemas.sql).
-- Poblacion: datasets-sinteticos/mantenimiento-predictivo-manufactura/generar_dataset_mantenimiento.py

CREATE TABLE IF NOT EXISTS raw_manufactura.eventos_falla_src (
    id_registro BIGSERIAL PRIMARY KEY,
    machine_id VARCHAR(10) NOT NULL,
    ts TIMESTAMP NOT NULL,
    tipo_maquina VARCHAR(30),
    fld_falla VARCHAR(30),        -- legacy: tipo_falla
    lote_origen VARCHAR(40),
    fecha_carga_batch DATE
);

COMMENT ON COLUMN raw_manufactura.eventos_falla_src.fld_falla IS
    'Legacy: corresponde a tipo_falla. Algunos eventos quedaron '
    'registrados dos veces (doble captura del operario y del sistema '
    'automatico de alarmas) -- ver dedup en staging.';

CREATE TABLE IF NOT EXISTS raw_manufactura.catalogo_objetos_minio (
    machine_id VARCHAR(10) PRIMARY KEY,
    bucket VARCHAR(60) NOT NULL,
    ruta_objeto VARCHAR(200) NOT NULL,
    fecha_carga_batch DATE
);

COMMENT ON TABLE raw_manufactura.catalogo_objetos_minio IS
    'Puntero a los CSV de lecturas de sensores en MinIO -- una fila por '
    'maquina. El ETL (infra/etl-raw-a-curated/manufactura.py) usa esta '
    'tabla para saber que objetos descargar y cargar a staging.';
