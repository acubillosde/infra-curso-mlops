# ETL raw → staging → curated

Un script por caso, cada uno documentando **cómo** se llega de la
extracción cruda (`raw_<caso>`) al dataset listo para feature engineering
(`curated_<caso>`), pasando por una capa intermedia estructuralmente
limpia pero sin decisiones de negocio resueltas (`staging_<caso>`).

Esto no es material de lectura pasiva: es el trabajo real que alguien
con el rol de *data steward* hace antes de que un data scientist pueda
confiar en una tabla. En los labs normales, el estudiante consume por
defecto `curated_<caso>` sin tener que ejecutar esto — pero si un
ejercicio específico lo pide (o si quieres entender de dónde salió cada
columna de `curated`), este es el lugar.

## Disponibles

| Caso | Script | Tipo | Estado |
|---|---|---|---|
| A — Banca | `banca.sql` | SQL puro | ✅ |
| B — Retail | `retail.sql` | SQL puro (une 3 fuentes) | ✅ |
| C — Fintech | `fintech.sql` | SQL puro | ✅ |
| D — Salud | `salud.sql` | SQL puro | ✅ |
| E — Manufactura | `manufactura.py` | Python (combina MinIO + Postgres) | ✅ |

## Cómo ejecutar cada uno

Requiere que `infra/docker` esté arriba (`docker compose up -d`) y que la
capa `raw_<caso>` correspondiente ya tenga datos — corre primero el
`generar_dataset_<caso>.py` del caso, con las variables de entorno de
`infra/docker/.env.example` cargadas.

```bash
# Banca
psql "postgresql://data_steward_banca:$DATA_STEWARD_BANCA_PASSWORD@localhost:5433/dw_curso_mlops" \
    -f infra/etl-raw-a-curated/banca.sql

# Retail
psql "postgresql://data_steward_retail:$DATA_STEWARD_RETAIL_PASSWORD@localhost:5433/dw_curso_mlops" \
    -f infra/etl-raw-a-curated/retail.sql

# Fintech
psql "postgresql://data_steward_fintech:$DATA_STEWARD_FINTECH_PASSWORD@localhost:5433/dw_curso_mlops" \
    -f infra/etl-raw-a-curated/fintech.sql

# Salud
psql "postgresql://data_steward_salud:$DATA_STEWARD_SALUD_PASSWORD@localhost:5433/dw_curso_mlops" \
    -f infra/etl-raw-a-curated/salud.sql

# Manufactura (Python -- combina MinIO + Postgres, ver el propio archivo)
cd infra/etl-raw-a-curated && python manufactura.py
```

Los cuatro scripts SQL son idempotentes (usan `TRUNCATE` antes de cada
`INSERT`); el de manufactura también. Cada uno termina con un reporte
rápido de conteo de filas por capa y de valores no resueltos en
`staging` (nulos, fechas/timestamps no parseados, etc., según el caso).

**Cada script requiere el rol `data_steward_<caso>` correspondiente** —
es el único con permiso de escritura en las tres capas. Ver
`infra/gobernanza-accesos.md`.

## Por qué manufactura es distinto

Los otros cuatro casos son SQL puro porque toda su capa `raw` vive en
Postgres. El Caso E no: las lecturas de sensores (series de tiempo de
alto volumen) viven como objetos CSV en MinIO, no como tabla relacional
— ver `infra/docker/init-db/sql/manufactura/01-schemas.sql` para el
razonamiento completo. Por eso su ETL necesita un cliente de MinIO
además de una conexión a Postgres, y por eso está en Python en vez de
SQL.
