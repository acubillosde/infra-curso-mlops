-- Caso A (banca) -- capa RAW: tal como "llegaria" del sistema fuente.
-- La poblacion de esta tabla la hace
-- datasets-sinteticos/scoring-crediticio-banca/generar_dataset_scoring_crediticio.py
-- (no este script, que solo crea la estructura vacia).

CREATE TABLE IF NOT EXISTS raw_banca.core_creditos (
    id_registro BIGSERIAL PRIMARY KEY,
    cliente_id VARCHAR(30) NOT NULL,
    periodo VARCHAR(10) NOT NULL,
    fecha_solicitud VARCHAR(20),      -- formatos MIXTOS: 'YYYY-MM-DD' y 'DD/MM/YYYY'
    edad INTEGER,
    genero VARCHAR(5),
    nivel_educativo VARCHAR(20),
    tipo_empleo VARCHAR(20),
    antiguedad_laboral_meses INTEGER,
    fld_042 VARCHAR(30),              -- legacy: ingresos_mensuales (texto, formato inconsistente)
    fld_057 NUMERIC(12, 2),           -- legacy: gastos_mensuales_estimados
    ratio_deuda_ingreso NUMERIC(6, 3), -- nulos reales, sin documentar
    num_creditos_activos INTEGER,
    num_productos_bancarios INTEGER,
    historial_pagos_atrasados_12m INTEGER,
    peor_mora_dias INTEGER,
    fld_089 INTEGER,                  -- legacy: score_buro_credito
    monto_solicitado NUMERIC(14, 2),
    plazo_meses INTEGER,
    tasa_interes_anual NUMERIC(6, 3),
    proposito_credito VARCHAR(20),
    region VARCHAR(30),
    default_90dias INTEGER,
    lote_origen VARCHAR(40),          -- identificador de lote/archivo de carga
    fecha_carga_batch DATE            -- fecha de ingestion de ESTE registro
);

COMMENT ON TABLE raw_banca.core_creditos IS
    'Extraccion cruda del core bancario legacy. Puede contener MAS de una '
    'fila por (cliente_id, periodo) -- ver lote_origen/fecha_carga_batch '
    'para resolver cual version es la vigente (ver etapa staging).';

COMMENT ON COLUMN raw_banca.core_creditos.fld_042 IS
    'Legacy: corresponde a ingresos_mensuales. Llega como texto porque el '
    'sistema fuente lo exporta sin tipo fijo (a veces con separador de '
    'miles, a veces con espacios). Ver infra/etl-raw-a-curated/banca.sql '
    'para el parseo a NUMERIC.';
COMMENT ON COLUMN raw_banca.core_creditos.fld_057 IS
    'Legacy: corresponde a gastos_mensuales_estimados.';
COMMENT ON COLUMN raw_banca.core_creditos.fld_089 IS
    'Legacy: corresponde a score_buro_credito.';
COMMENT ON COLUMN raw_banca.core_creditos.lote_origen IS
    'Identificador del lote/archivo de carga. Un mismo (cliente_id, '
    'periodo) puede tener mas de un lote si hubo una recarga correctiva '
    '-- el lote/fecha mas reciente es el vigente.';

CREATE INDEX IF NOT EXISTS idx_raw_banca_cliente_periodo
    ON raw_banca.core_creditos (cliente_id, periodo);
