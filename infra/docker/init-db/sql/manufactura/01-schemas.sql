-- Caso E (manufactura) -- creacion de los tres esquemas de la bodega.
-- Ver infra/gobernanza-accesos.md.
--
-- DIFERENCIA ARQUITECTONICA respecto a los otros cuatro casos: las
-- lecturas de sensores (series de tiempo, ~43,200 filas/maquina x 20
-- maquinas) NO viven como tabla `raw` en Postgres -- viven como objetos
-- CSV en MinIO (bucket `raw-manufactura`), partición por maquina. Esto
-- simula el patron real de un data lake para telemetria IoT: el dato
-- crudo de alto volumen aterriza como archivos en almacenamiento de
-- objetos, no directamente en una tabla relacional. Postgres, en la
-- capa raw de este caso, solo guarda (a) los eventos de falla
-- (estructurados, bajo volumen) y (b) un catalogo de que objetos existen
-- en MinIO y donde.

CREATE SCHEMA IF NOT EXISTS raw_manufactura;
CREATE SCHEMA IF NOT EXISTS staging_manufactura;
CREATE SCHEMA IF NOT EXISTS curated_manufactura;

COMMENT ON SCHEMA raw_manufactura IS
    'Caso E (manufactura): eventos_falla_src (estructurado, con nombre '
    'de campo opaco y posibles duplicados) + catalogo_objetos_minio '
    '(puntero a los CSV de lecturas de sensores en MinIO). Las lecturas '
    'de sensores en si NO estan aqui -- estan en MinIO. Acceso: solo '
    'data_steward_manufactura.';

COMMENT ON SCHEMA staging_manufactura IS
    'Caso E (manufactura): lecturas_sensores (cargada desde MinIO por '
    'infra/etl-raw-a-curated/manufactura.py, con la correccion de '
    'unidades de temperatura ya aplicada) + eventos_falla (deduplicada). '
    'tipo_falla SIGUE presente en lecturas_sensores aqui -- la exclusion '
    'ocurre en curated.';

COMMENT ON SCHEMA curated_manufactura IS
    'Caso E (manufactura): lecturas_features EXCLUYE tipo_falla (riesgo '
    'de fuga de informacion: tipo_falla solo se conoce en el momento '
    'exacto de la falla -- ver la politica anti-leakage del Sprint 2 en '
    '03-casos-harvard/caso-E-manufactura, "Plan analitico tecnico"). '
    'eventos_falla SI conserva tipo_falla -- es una tabla de diagnostico '
    'post-hoc, no una fuente de features de entrenamiento.';
