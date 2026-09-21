-- Caso E (manufactura) -- capa CURATED.
-- Poblacion: infra/etl-raw-a-curated/manufactura.py

CREATE TABLE IF NOT EXISTS curated_manufactura.lecturas_features (
    ts TIMESTAMP NOT NULL,
    machine_id VARCHAR(10) NOT NULL,
    tipo_maquina VARCHAR(30),
    linea_produccion VARCHAR(10),
    temperatura_c NUMERIC(6, 2),
    vibracion_mm_s NUMERIC(6, 3),
    presion_bar NUMERIC(6, 2),
    rpm NUMERIC(8, 1),
    horas_operacion_acumuladas NUMERIC(8, 1),
    falla INTEGER,
    horas_para_siguiente_falla NUMERIC(6, 1),
    PRIMARY KEY (machine_id, ts)
);

COMMENT ON TABLE curated_manufactura.lecturas_features IS
    'Excluye tipo_falla (fuga de informacion -- ver 01-schemas.sql). '
    'Conserva falla (flag binario) y horas_para_siguiente_falla (target '
    'de RUL): ninguno de los dos revela informacion no disponible en el '
    'momento de la prediccion, a diferencia de tipo_falla.';

CREATE TABLE IF NOT EXISTS curated_manufactura.eventos_falla (
    machine_id VARCHAR(10) NOT NULL,
    ts TIMESTAMP NOT NULL,
    tipo_maquina VARCHAR(30),
    tipo_falla VARCHAR(30),
    PRIMARY KEY (machine_id, ts)
);

COMMENT ON TABLE curated_manufactura.eventos_falla IS
    'Tabla de diagnostico post-hoc (para el analisis exploratorio de los '
    'Exhibits del caso, no para features de entrenamiento). SI incluye '
    'tipo_falla -- ese es justamente su proposito.';
