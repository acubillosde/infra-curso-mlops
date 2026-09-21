-- Caso A (banca) -- capa CURATED: lista para feature engineering, solo
-- con columnas aprobadas por el Data Steward. La poblacion la hace
-- infra/etl-raw-a-curated/banca.sql (no este script).
--
-- De las 21 columnas de negocio de staging, curated expone 18. Quedan
-- fuera (ver infra/gobernanza-accesos.md para la justificacion completa):
--   - genero, region: variables sensibles / proxies de discriminacion.
--   - fecha_solicitud: redundante con `periodo` para efectos de
--     modelado: se conserva en staging para trazabilidad, no aqui.

CREATE TABLE IF NOT EXISTS curated_banca.creditos_features (
    cliente_id VARCHAR(30) NOT NULL,
    periodo VARCHAR(10) NOT NULL,
    edad INTEGER,
    nivel_educativo VARCHAR(20),
    tipo_empleo VARCHAR(20),
    antiguedad_laboral_meses INTEGER,
    ingresos_mensuales NUMERIC(12, 2),
    gastos_mensuales_estimados NUMERIC(12, 2),
    ratio_deuda_ingreso NUMERIC(6, 3),
    num_creditos_activos INTEGER,
    num_productos_bancarios INTEGER,
    historial_pagos_atrasados_12m INTEGER,
    peor_mora_dias INTEGER,
    score_buro_credito INTEGER,
    monto_solicitado NUMERIC(14, 2),
    plazo_meses INTEGER,
    tasa_interes_anual NUMERIC(6, 3),
    proposito_credito VARCHAR(20),
    default_90dias INTEGER,
    PRIMARY KEY (cliente_id, periodo)
);

COMMENT ON TABLE curated_banca.creditos_features IS
    'Lista para feature engineering. Excluye genero, region (gobernanza '
    'anti-discriminacion) y fecha_solicitud (metadata sin valor de '
    'modelado). Ver infra/gobernanza-accesos.md, seccion "Que columnas de '
    'raw NO llegan a curated y por que".';
