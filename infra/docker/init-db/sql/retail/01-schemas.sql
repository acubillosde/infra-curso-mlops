-- Caso B (retail) -- creacion de los tres esquemas de la bodega.
-- Ver infra/gobernanza-accesos.md para el detalle completo.

CREATE SCHEMA IF NOT EXISTS raw_retail;
CREATE SCHEMA IF NOT EXISTS staging_retail;
CREATE SCHEMA IF NOT EXISTS curated_retail;

COMMENT ON SCHEMA raw_retail IS
    'Caso B (retail): tres tablas fuente tal como llegarian de los '
    'sistemas de e-commerce, catalogo e identidad de usuario -- sin unir '
    'entre si, con nombres opacos e inconsistencias de formato. Acceso: '
    'solo data_steward_retail.';

COMMENT ON SCHEMA staging_retail IS
    'Caso B (retail): las tres fuentes ya limpias estructuralmente '
    '(tipos correctos, categorias normalizadas, deduplicadas) pero SIN '
    'unir en una sola tabla de features todavia. Acceso: '
    'data_steward_retail (completo), data_scientist_retail (columnas '
    'aprobadas).';

COMMENT ON SCHEMA curated_retail IS
    'Caso B (retail): una sola tabla denormalizada, ya unida y lista '
    'para feature engineering -- la fuente que consume Featureform como '
    'offline store (ver 04-stack-tecnico/nivel2-feature-store). Acceso: '
    'data_steward_retail y data_scientist_retail.';
