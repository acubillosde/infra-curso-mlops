-- Caso A (banca) -- capa STAGING: estructuralmente limpia, sin resolver
-- decisiones de calidad de negocio todavia. La poblacion la hace
-- infra/etl-raw-a-curated/banca.sql (no este script).

CREATE TABLE IF NOT EXISTS staging_banca.creditos_staging (
    cliente_id VARCHAR(30) NOT NULL,
    periodo VARCHAR(10) NOT NULL,
    fecha_solicitud DATE,
    edad INTEGER,
    genero VARCHAR(5),
    nivel_educativo VARCHAR(20),
    tipo_empleo VARCHAR(20),
    antiguedad_laboral_meses INTEGER,
    ingresos_mensuales NUMERIC(12, 2),
    gastos_mensuales_estimados NUMERIC(12, 2),
    ratio_deuda_ingreso NUMERIC(6, 3),  -- nulos preservados a proposito
    num_creditos_activos INTEGER,
    num_productos_bancarios INTEGER,
    historial_pagos_atrasados_12m INTEGER,
    peor_mora_dias INTEGER,
    score_buro_credito INTEGER,
    monto_solicitado NUMERIC(14, 2),
    plazo_meses INTEGER,
    tasa_interes_anual NUMERIC(6, 3),
    proposito_credito VARCHAR(20),
    region VARCHAR(30),
    default_90dias INTEGER,
    PRIMARY KEY (cliente_id, periodo)
);

COMMENT ON TABLE staging_banca.creditos_staging IS
    'Deduplicada (una fila por cliente_id+periodo, ver ETL), con tipos '
    'correctos y nombres legibles. Los nulos de ratio_deuda_ingreso se '
    'preservan sin resolver: es una decision de modelado, no de limpieza '
    'estructural (ver lab-nivel1-semiautomatizado/src/features.py, que ya '
    'trae una constante de imputacion documentada para este campo).';
