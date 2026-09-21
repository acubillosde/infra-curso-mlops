-- Caso C (fintech/fraude) -- creacion de los tres esquemas de la bodega.
-- Ver infra/gobernanza-accesos.md.

CREATE SCHEMA IF NOT EXISTS raw_fintech;
CREATE SCHEMA IF NOT EXISTS staging_fintech;
CREATE SCHEMA IF NOT EXISTS curated_fintech;

COMMENT ON SCHEMA raw_fintech IS
    'Caso C (fintech): transacciones y catalogo de usuarios tal como '
    'llegarian del procesador de pagos. Nombres opacos, timestamp en '
    'formatos mixtos, sin deduplicar. Acceso: solo data_steward_fintech.';

COMMENT ON SCHEMA staging_fintech IS
    'Caso C (fintech): estructuralmente limpia y deduplicada. '
    'CONTIENE es_cuenta_riesgo (la variable "oraculo" -- ver nota en '
    'datasets-sinteticos/fraude-fintech/data-dictionary.md) porque '
    'staging es donde el data steward audita como se genero el fraude '
    'sintetico, no donde se construyen features de un modelo real.';

COMMENT ON SCHEMA curated_fintech IS
    'Caso C (fintech): lista para feature engineering. EXCLUYE '
    'es_cuenta_riesgo -- es la exclusion de gobierno mas critica de '
    'todo el curso: exponerla en curated seria fuga de informacion '
    '(data leakage) real, no solo un riesgo teorico. Ver '
    'infra/gobernanza-accesos.md.';
