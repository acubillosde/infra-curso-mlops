-- Caso C (fintech/fraude) -- capa RAW.
-- Poblacion: datasets-sinteticos/fraude-fintech/generar_dataset_fraude_fintech.py

CREATE TABLE IF NOT EXISTS raw_fintech.transacciones_src (
    id_registro BIGSERIAL PRIMARY KEY,
    transaction_id VARCHAR(20) NOT NULL,
    ts_texto VARCHAR(30),         -- legacy: timestamp en formatos MIXTOS (ISO vs 'DD-MM-YYYY HH24:MI:SS')
    user_id VARCHAR(20),
    fld_003 VARCHAR(20),          -- legacy: monto (texto, con separador de miles inconsistente)
    canal VARCHAR(20),
    categoria_comercio VARCHAR(30),
    pais_residencia_usuario VARCHAR(5),
    pais_transaccion VARCHAR(5),
    pais_distinto_residencia INTEGER,
    antiguedad_cuenta_dias INTEGER,
    es_cuenta_riesgo INTEGER,      -- variable "oraculo" -- ver nota abajo
    es_fraude INTEGER,
    lote_origen VARCHAR(40),
    fecha_carga_batch DATE
);

COMMENT ON COLUMN raw_fintech.transacciones_src.fld_003 IS
    'Legacy: corresponde a monto. Llega como texto porque el procesador '
    'de pagos lo exporta con separador de miles en montos altos (ej. '
    '"1,234.50") de forma inconsistente -- ver infra/etl-raw-a-curated/fintech.sql.';
COMMENT ON COLUMN raw_fintech.transacciones_src.es_cuenta_riesgo IS
    'ADVERTENCIA DE FUGA (leakage): esta columna se uso para GENERAR el '
    'fraude sintetico -- en produccion real esta senal no existiria de '
    'forma tan directa en el momento de decidir. Por eso NUNCA llega a '
    'curated_fintech (ver 01-schemas.sql y '
    '04-stack-tecnico/lab-nivel2-cicd/src/comparar_challenger.py, que ya '
    'trae esta misma advertencia en el codigo del lab).';

CREATE INDEX IF NOT EXISTS idx_raw_fintech_transaction ON raw_fintech.transacciones_src (transaction_id);

CREATE TABLE IF NOT EXISTS raw_fintech.catalogo_usuarios_src (
    user_id VARCHAR(20) PRIMARY KEY,
    pais_residencia VARCHAR(5),
    antiguedad_cuenta_dias INTEGER,
    limite_transaccion NUMERIC(12, 2),
    es_cuenta_riesgo_texto VARCHAR(10)  -- 'True'/'False' o '1'/'0' segun el lote de carga
);

COMMENT ON COLUMN raw_fintech.catalogo_usuarios_src.es_cuenta_riesgo_texto IS
    'Booleano representado como texto con dos convenciones distintas '
    'mezcladas (True/False y 1/0) -- normalizar a booleano en staging.';
