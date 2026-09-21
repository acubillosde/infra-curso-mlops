-- ETL raw_banca -> staging_banca -> curated_banca (Caso A)
--
-- Requiere el rol data_steward_banca (el unico con permiso de escritura
-- en las tres capas -- ver infra/gobernanza-accesos.md).
--
-- Uso:
--   psql "postgresql://data_steward_banca:$DATA_STEWARD_BANCA_PASSWORD@localhost:5433/dw_curso_mlops" \
--       -f infra/etl-raw-a-curated/banca.sql
--
-- Cuando correrlo: despues de que
-- datasets-sinteticos/scoring-crediticio-banca/generar_dataset_scoring_crediticio.py
-- puebla raw_banca.core_creditos. Es idempotente (TRUNCATE + INSERT): se
-- puede correr las veces que haga falta sin acumular duplicados.

BEGIN;

-- =========================================================================
-- 1) raw_banca -> staging_banca
-- =========================================================================
-- Decisiones de esta etapa (limpieza ESTRUCTURAL, no de negocio):
--
--   a) Deduplicar por (cliente_id, periodo): un mismo cliente/periodo
--      puede tener mas de una fila en raw si hubo una recarga de lote
--      correctiva (ver columna lote_origen/fecha_carga_batch). Nos
--      quedamos con la fila de fecha_carga_batch mas reciente -- en
--      caso de empate exacto, con el id_registro mas alto (la ultima
--      insertada).
--   b) Parsear fecha_solicitud, que en raw llega en dos formatos mixtos
--      ('YYYY-MM-DD' y 'DD/MM/YYYY') -- cualquier otro formato queda en
--      NULL para que se note en el reporte de calidad, no se descarta
--      la fila completa.
--   c) Convertir fld_042 (texto, con separador de miles y/o espacios
--      sobrantes segun como lo exporto el sistema fuente) a NUMERIC.
--   d) Renombrar los tres campos legacy a su nombre de negocio:
--      fld_042 -> ingresos_mensuales, fld_057 -> gastos_mensuales_estimados,
--      fld_089 -> score_buro_credito.
--   e) NO se resuelven los nulos de ratio_deuda_ingreso en esta etapa:
--      es una decision de modelado (ver
--      lab-nivel1-semiautomatizado/src/features.py), no de limpieza
--      estructural.

TRUNCATE TABLE staging_banca.creditos_staging;

INSERT INTO staging_banca.creditos_staging (
    cliente_id, periodo, fecha_solicitud, edad, genero, nivel_educativo,
    tipo_empleo, antiguedad_laboral_meses, ingresos_mensuales,
    gastos_mensuales_estimados, ratio_deuda_ingreso, num_creditos_activos,
    num_productos_bancarios, historial_pagos_atrasados_12m, peor_mora_dias,
    score_buro_credito, monto_solicitado, plazo_meses, tasa_interes_anual,
    proposito_credito, region, default_90dias
)
SELECT DISTINCT ON (cliente_id, periodo)
    cliente_id,
    periodo,
    CASE
        WHEN fecha_solicitud ~ '^\d{4}-\d{2}-\d{2}$'
            THEN fecha_solicitud::date
        WHEN fecha_solicitud ~ '^\d{2}/\d{2}/\d{4}$'
            THEN to_date(fecha_solicitud, 'DD/MM/YYYY')
        ELSE NULL
    END AS fecha_solicitud,
    edad,
    genero,
    nivel_educativo,
    tipo_empleo,
    antiguedad_laboral_meses,
    NULLIF(regexp_replace(fld_042, '[,\s]', '', 'g'), '')::numeric AS ingresos_mensuales,
    fld_057 AS gastos_mensuales_estimados,
    ratio_deuda_ingreso,
    num_creditos_activos,
    num_productos_bancarios,
    historial_pagos_atrasados_12m,
    peor_mora_dias,
    fld_089 AS score_buro_credito,
    monto_solicitado,
    plazo_meses,
    tasa_interes_anual,
    proposito_credito,
    region,
    default_90dias
FROM raw_banca.core_creditos
ORDER BY cliente_id, periodo, fecha_carga_batch DESC, id_registro DESC;

-- =========================================================================
-- 2) staging_banca -> curated_banca
-- =========================================================================
-- Decision de gobierno de datos aprobada por el Data Steward (ver
-- infra/gobernanza-accesos.md, seccion "Que columnas de raw/staging NO
-- llegan a curated y por que"): de las 21 columnas de negocio de
-- staging, curated expone 18. Quedan fuera genero, region (variables
-- sensibles / proxy de discriminacion) y fecha_solicitud (metadata
-- temporal sin valor de modelado adicional a `periodo`).

TRUNCATE TABLE curated_banca.creditos_features;

INSERT INTO curated_banca.creditos_features (
    cliente_id, periodo, edad, nivel_educativo, tipo_empleo,
    antiguedad_laboral_meses, ingresos_mensuales, gastos_mensuales_estimados,
    ratio_deuda_ingreso, num_creditos_activos, num_productos_bancarios,
    historial_pagos_atrasados_12m, peor_mora_dias, score_buro_credito,
    monto_solicitado, plazo_meses, tasa_interes_anual, proposito_credito,
    default_90dias
)
SELECT
    cliente_id, periodo, edad, nivel_educativo, tipo_empleo,
    antiguedad_laboral_meses, ingresos_mensuales, gastos_mensuales_estimados,
    ratio_deuda_ingreso, num_creditos_activos, num_productos_bancarios,
    historial_pagos_atrasados_12m, peor_mora_dias, score_buro_credito,
    monto_solicitado, plazo_meses, tasa_interes_anual, proposito_credito,
    default_90dias
FROM staging_banca.creditos_staging;

COMMIT;

-- =========================================================================
-- 3) Reporte rapido de calidad (informativo, no modifica nada)
-- =========================================================================
SELECT 'raw_banca.core_creditos' AS tabla, count(*) AS filas FROM raw_banca.core_creditos
UNION ALL
SELECT 'staging_banca.creditos_staging (tras dedup)', count(*) FROM staging_banca.creditos_staging
UNION ALL
SELECT 'curated_banca.creditos_features', count(*) FROM curated_banca.creditos_features;

SELECT
    count(*) FILTER (WHERE ratio_deuda_ingreso IS NULL) AS nulos_ratio_deuda_ingreso,
    count(*) FILTER (WHERE fecha_solicitud IS NULL) AS fechas_no_parseadas
FROM staging_banca.creditos_staging;
