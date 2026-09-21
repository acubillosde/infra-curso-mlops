-- Caso D (salud) -- creacion de los tres esquemas de la bodega.
-- Ver infra/gobernanza-accesos.md.

CREATE SCHEMA IF NOT EXISTS raw_salud;
CREATE SCHEMA IF NOT EXISTS staging_salud;
CREATE SCHEMA IF NOT EXISTS curated_salud;

COMMENT ON SCHEMA raw_salud IS
    'Caso D (salud): egresos hospitalarios tal como llegarian del '
    'sistema de historia clinica. Nombres opacos, booleanos clinicos con '
    'convenciones mixtas, sin deduplicar. Acceso: solo data_steward_salud.';

COMMENT ON SCHEMA staging_salud IS
    'Caso D (salud): estructuralmente limpia y deduplicada, con TODAS '
    'las columnas de negocio (incluyendo nivel_socioeconomico y '
    'seguro_medico). Acceso: data_steward_salud (completo), '
    'data_scientist_salud (columnas aprobadas -- ver 05-roles.sql).';

COMMENT ON SCHEMA curated_salud IS
    'Caso D (salud): lista para feature engineering. EXCLUYE '
    'nivel_socioeconomico y seguro_medico -- las dos variables que el '
    'Exhibit 2 de 03-casos-harvard/caso-D-salud identifica como el '
    'mecanismo REAL de sesgo del caso (mas fuerte que edad/genero, que '
    'SI permanecen en curated). Ver infra/gobernanza-accesos.md.';
