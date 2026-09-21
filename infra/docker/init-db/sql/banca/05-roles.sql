-- Caso A (banca) -- roles de acceso.
-- Ver infra/gobernanza-accesos.md para el razonamiento completo y el
-- procedimiento de solicitud de acceso adicional.

\getenv ds_password DATA_SCIENTIST_BANCA_PASSWORD
\getenv dst_password DATA_STEWARD_BANCA_PASSWORD

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_scientist_banca') THEN
        CREATE ROLE data_scientist_banca LOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'data_steward_banca') THEN
        CREATE ROLE data_steward_banca LOGIN;
    END IF;
END
$$;

ALTER ROLE data_scientist_banca WITH PASSWORD :'ds_password';
ALTER ROLE data_steward_banca WITH PASSWORD :'dst_password';

-- Data Steward: dueno del proceso ETL y de las decisiones de gobierno de
-- datos (equivalente al rol de Mateo/Head of Data Science en el caso).
-- Acceso completo a las tres capas.
GRANT USAGE ON SCHEMA raw_banca, staging_banca, curated_banca TO data_steward_banca;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA raw_banca TO data_steward_banca;
-- Las tablas de raw_banca usan BIGSERIAL (id_registro); TRUNCATE ...
-- RESTART IDENTITY requiere privilegios sobre la secuencia asociada,
-- no solo sobre la tabla (GRANT ALL en tablas no cubre secuencias).
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA raw_banca TO data_steward_banca;
-- GRANT por si solo no basta para RESTART IDENTITY -- Postgres exige
-- ser DUENO de la secuencia, y una secuencia ligada a una columna
-- BIGSERIAL no puede cambiar de dueno de forma independiente: hay
-- que cambiar el dueno de la TABLA, y la secuencia sigue el cambio.
-- El data steward es quien corre el generador/ETL que hace ese
-- TRUNCATE, asi que tiene sentido que sea su dueno.
ALTER TABLE raw_banca.core_creditos OWNER TO data_steward_banca;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA staging_banca TO data_steward_banca;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA curated_banca TO data_steward_banca;

-- Data Scientist: el rol que un estudiante usa por defecto en los labs.
-- SIN NINGUN acceso a raw_banca (contiene fld_* sin resolver y filas
-- duplicadas sin depurar -- no es una capa de negocio, es la extraccion
-- cruda del sistema fuente).
GRANT USAGE ON SCHEMA curated_banca TO data_scientist_banca;
GRANT SELECT ON ALL TABLES IN SCHEMA curated_banca TO data_scientist_banca;

-- En staging, acceso solo a las columnas aprobadas -- excluye
-- explicitamente genero y region (privilegio a nivel de COLUMNA, no de
-- tabla completa). Ver infra/gobernanza-accesos.md, seccion "Como
-- solicitar acceso a una columna restringida" para el procedimiento con
-- el que un estudiante ampliaria esto si su analisis lo requiere.
GRANT USAGE ON SCHEMA staging_banca TO data_scientist_banca;
GRANT SELECT (
    cliente_id, periodo, fecha_solicitud, edad, nivel_educativo, tipo_empleo,
    antiguedad_laboral_meses, ingresos_mensuales, gastos_mensuales_estimados,
    ratio_deuda_ingreso, num_creditos_activos, num_productos_bancarios,
    historial_pagos_atrasados_12m, peor_mora_dias, score_buro_credito,
    monto_solicitado, plazo_meses, tasa_interes_anual, proposito_credito,
    default_90dias
) ON staging_banca.creditos_staging TO data_scientist_banca;
