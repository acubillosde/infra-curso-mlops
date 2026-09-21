"""ETL raw -> staging -> curated (Caso E, manufactura).

A diferencia de los otros cuatro casos, este ETL es Python (no SQL puro)
porque tiene que combinar dos fuentes de naturaleza distinta:

- Las lecturas de sensores viven como objetos CSV en MinIO (bucket
  `raw-manufactura`, un archivo por maquina) -- ver
  infra/docker/init-db/sql/manufactura/01-schemas.sql para por que.
- Los eventos de falla viven en Postgres (raw_manufactura.eventos_falla_src).

Requiere el rol data_steward_manufactura para Postgres, y las
credenciales de MinIO de infra/docker/.env.example.

Uso:
    cd infra/etl-raw-a-curated
    python manufactura.py
"""
from __future__ import annotations

import io
import os

import pandas as pd
from minio import Minio
from sqlalchemy import create_engine, text

# Tres de las 20 maquinas reportaban temperatura en Fahrenheit por un
# error de calibracion del PLC durante toda su historia -- este es el
# hallazgo que el Data Steward ya investigo y documento (un estudiante
# en el rol de data scientist, trabajando contra staging/curated, nunca
# ve este arreglo -- solo veria valores de temperatura implausiblemente
# altos en raw/MinIO si decidiera ir a mirar ahi, ver
# infra/gobernanza-accesos.md).
MAQUINAS_CON_TEMPERATURA_EN_FAHRENHEIT = {"MAQ-003", "MAQ-011", "MAQ-017"}


def _conexion_postgres():
    host = os.environ.get("WAREHOUSE_HOST", "localhost")
    port = os.environ.get("WAREHOUSE_PORT", "5433")
    db = os.environ.get("WAREHOUSE_DB_NAME", "dw_curso_mlops")
    user = os.environ.get("DATA_STEWARD_MANUFACTURA_USER", "data_steward_manufactura")
    password = os.environ["DATA_STEWARD_MANUFACTURA_PASSWORD"]
    url = f"postgresql+psycopg2://{user}:{password}@{host}:{port}/{db}"
    return create_engine(url, connect_args={"connect_timeout": 5})


def _cliente_minio() -> Minio:
    endpoint = os.environ.get("MINIO_ENDPOINT", "localhost:9000")
    access_key = os.environ.get("MINIO_ROOT_USER", "minioadmin_local_dev")
    secret_key = os.environ.get("MINIO_ROOT_PASSWORD", "minioadmin_local_dev")
    return Minio(endpoint, access_key=access_key, secret_key=secret_key, secure=False)


def cargar_lecturas_sensores_desde_minio(engine, minio_client: Minio) -> pd.DataFrame:
    """Descarga cada CSV de MinIO (uno por maquina), corrige la unidad de
    temperatura donde corresponda, y devuelve un unico DataFrame."""
    catalogo = pd.read_sql(
        "SELECT machine_id, bucket, ruta_objeto FROM raw_manufactura.catalogo_objetos_minio",
        engine,
    )

    partes = []
    for _, fila in catalogo.iterrows():
        respuesta = minio_client.get_object(fila["bucket"], fila["ruta_objeto"])
        try:
            df_maquina = pd.read_csv(io.BytesIO(respuesta.read()))
        finally:
            respuesta.close()
            respuesta.release_conn()

        if fila["machine_id"] in MAQUINAS_CON_TEMPERATURA_EN_FAHRENHEIT:
            df_maquina["temperatura_c"] = (df_maquina["temperatura_c"] - 32) * 5 / 9

        partes.append(df_maquina)

    df = pd.concat(partes, ignore_index=True)
    df["timestamp"] = pd.to_datetime(df["timestamp"])
    return df


def cargar_eventos_falla_deduplicados(engine) -> pd.DataFrame:
    """Lee raw_manufactura.eventos_falla_src y deduplica -- algunos
    eventos quedaron registrados dos veces (doble captura operario +
    sistema de alarmas)."""
    df = pd.read_sql(
        "SELECT machine_id, ts, tipo_maquina, fld_falla AS tipo_falla "
        "FROM raw_manufactura.eventos_falla_src ORDER BY machine_id, ts",
        engine,
    )
    return df.drop_duplicates(subset=["machine_id", "ts"], keep="first")


def ejecutar_etl() -> dict:
    engine = _conexion_postgres()
    minio_client = _cliente_minio()

    # --- 1) raw (MinIO + Postgres) -> staging ---------------------------
    lecturas = cargar_lecturas_sensores_desde_minio(engine, minio_client)
    eventos = cargar_eventos_falla_deduplicados(engine)

    with engine.begin() as conn:
        conn.execute(text("TRUNCATE TABLE staging_manufactura.lecturas_sensores"))
        conn.execute(text("TRUNCATE TABLE staging_manufactura.eventos_falla"))

    lecturas_staging = lecturas.rename(columns={"timestamp": "ts"})
    lecturas_staging.to_sql(
        "lecturas_sensores", engine, schema="staging_manufactura", if_exists="append", index=False
    )
    eventos.to_sql(
        "eventos_falla", engine, schema="staging_manufactura", if_exists="append", index=False
    )

    # --- 2) staging -> curated -------------------------------------------
    # lecturas_features excluye tipo_falla (fuga de informacion, ver
    # infra/docker/init-db/sql/manufactura/01-schemas.sql).
    lecturas_curated = lecturas_staging.drop(columns=["tipo_falla"])

    with engine.begin() as conn:
        conn.execute(text("TRUNCATE TABLE curated_manufactura.lecturas_features"))
        conn.execute(text("TRUNCATE TABLE curated_manufactura.eventos_falla"))

    lecturas_curated.to_sql(
        "lecturas_features", engine, schema="curated_manufactura", if_exists="append", index=False
    )
    eventos.to_sql(
        "eventos_falla", engine, schema="curated_manufactura", if_exists="append", index=False
    )

    resumen = {
        "filas_lecturas": len(lecturas_staging),
        "filas_eventos_falla": len(eventos),
        "maquinas_corregidas_fahrenheit": sorted(MAQUINAS_CON_TEMPERATURA_EN_FAHRENHEIT),
    }
    print(resumen)
    return resumen


if __name__ == "__main__":
    ejecutar_etl()
