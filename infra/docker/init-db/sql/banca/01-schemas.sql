-- Caso A (banca) -- creacion de los tres esquemas de la bodega.
-- Ver infra/gobernanza-accesos.md para el detalle completo de quien
-- puede leer que, y por que.

CREATE SCHEMA IF NOT EXISTS raw_banca;
CREATE SCHEMA IF NOT EXISTS staging_banca;
CREATE SCHEMA IF NOT EXISTS curated_banca;

COMMENT ON SCHEMA raw_banca IS
    'Caso A (banca): datos tal como llegarian del core bancario legacy. '
    'Sin deduplicar, con nombres de campo opacos (fld_NNN) y al menos una '
    'inconsistencia de tipo de dato sin resolver. Acceso: solo '
    'data_steward_banca.';

COMMENT ON SCHEMA staging_banca IS
    'Caso A (banca): datos estructuralmente limpios (tipos correctos, '
    'deduplicados, nombres legibles) pero SIN resolver decisiones de '
    'calidad de negocio (los nulos de ratio_deuda_ingreso se preservan). '
    'Acceso: data_steward_banca (completo), data_scientist_banca '
    '(columnas aprobadas -- ver 05-roles.sql).';

COMMENT ON SCHEMA curated_banca IS
    'Caso A (banca): lista para feature engineering, solo con las '
    'columnas que el Data Steward aprobo exponer. Acceso: '
    'data_steward_banca y data_scientist_banca, lectura completa de esta '
    'capa.';
