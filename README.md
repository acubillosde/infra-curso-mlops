# infra-curso-mlops

Infraestructura compartida del curso MLOps: el stack local de Postgres +
Airflow + MLflow (`infra/docker/`), los scripts de ETL raw→curated por
caso (`infra/etl-raw-a-curated/`), la política de gobernanza de accesos
(`infra/gobernanza-accesos.md`) y la referencia de CI (`infra/github-actions/`).

Vive en su propio repositorio porque es **un solo stack compartido por
los 5 casos** (una sola instancia de Postgres con un schema por caso,
un solo Airflow) -- no se puede partir limpiamente por caso, y
duplicarlo en cada repo de caso multiplicaría el mismo Postgres/Airflow
por cada uno sin necesidad.

## Quién depende de este repo

- El monorepo del curso (`curso-mlops` / `curso-mlops-soluciones`) --
  clónalo como hermano (mismo directorio padre).
- Cada repositorio de caso extraído de `03-casos-harvard/`
  (`caso-A-banca-estudiante`, `caso-A-banca-solucion`, etc.) -- mismo requisito: hermano en
  el mismo directorio padre.

**Y al revés: este repo depende de `curso-mlops`.** El contenedor de
Airflow (`infra/docker/docker-compose.yml`) monta
`../../../curso-mlops:/opt/airflow/curso-mlops` -- es decir, asume que
`curso-mlops` está clonado como hermano de `infra-curso-mlops`, para
que los DAGs puedan importar `04-stack-tecnico/*/src` y leer
`datasets-sinteticos/`. Si tu checkout no sigue ese layout de hermanos,
ajusta esa línea antes de `docker compose up -d`.

Además monta los cinco repos de caso, también como hermanos, en `/opt/airflow/casos/<caso>` (por ejemplo `../caso-A-banca-estudiante` → `/opt/airflow/casos/caso-A-banca`). La variante se elige con `CASO_VARIANTE` en `infra/docker/.env` (`estudiante` por defecto; `solucion` es solo para el docente). El repo debe estar en la rama `nivel-2-cicd` o posterior, que es donde vive el DAG (`proyecto-analitico/pipelines/dag_reentrenamiento.py`) que importa el paquete desde esa ruta.

Todas las rutas relativas en READMEs, notebooks y scripts que dicen
`infra/docker/...` asumen que este repo está clonado como
`infra-curso-mlops/` junto a quien lo referencia, es decir la ruta
completa es `../infra-curso-mlops/infra/docker/...` (ajusta el número
de `../` según la profundidad de quien lo referencia).

## Cómo levantar el stack

```bash
cd infra-curso-mlops/infra/docker
cp .env.example .env
docker compose up -d
```

Ver `infra/gobernanza-accesos.md` para las credenciales por rol y caso,
y `infra/etl-raw-a-curated/README.md` para el flujo de carga por caso.
