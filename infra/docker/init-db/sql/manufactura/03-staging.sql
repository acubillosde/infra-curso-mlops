-- Caso E (manufactura) -- capa STAGING.
-- Poblacion: infra/etl-raw-a-curated/manufactura.py (Python, no SQL --
-- porque tiene que leer objetos de MinIO ademas de consultar Postgres).

CREATE TABLE IF NOT EXISTS staging_manufactura.lecturas_sensores (
    ts TIMESTAMP NOT NULL,
    machine_id VARCHAR(10) NOT NULL,
    tipo_maquina VARCHAR(30),
    linea_produccion VARCHAR(10),
    temperatura_c NUMERIC(6, 2),   -- ya corregida a Celsius (ver ETL)
    vibracion_mm_s NUMERIC(6, 3),
    presion_bar NUMERIC(6, 2),
    rpm NUMERIC(8, 1),
    horas_operacion_acumuladas NUMERIC(8, 1),
    falla INTEGER,
    tipo_falla VARCHAR(30),        -- se preserva SOLO en staging, ver 01-schemas.sql
    horas_para_siguiente_falla NUMERIC(6, 1),
    PRIMARY KEY (machine_id, ts)
);

CREATE TABLE IF NOT EXISTS staging_manufactura.eventos_falla (
    machine_id VARCHAR(10) NOT NULL,
    ts TIMESTAMP NOT NULL,
    tipo_maquina VARCHAR(30),
    tipo_falla VARCHAR(30),
    PRIMARY KEY (machine_id, ts)
);

COMMENT ON TABLE staging_manufactura.lecturas_sensores IS
    'Cargada desde los CSV de MinIO, con la correccion de unidades de '
    'temperatura ya aplicada (3 de las 20 maquinas reportaban en '
    'Fahrenheit por un error de calibracion del PLC -- ver el ETL para '
    'el detalle exacto de que maquinas y como se detecto).';
