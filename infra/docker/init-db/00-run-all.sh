#!/bin/bash
# Entrypoint de inicializacion de la bodega de datos (montado en
# /docker-entrypoint-initdb.d/00-run-all.sh -- Postgres lo ejecuta
# automaticamente, una sola vez, la primera vez que arranca el contenedor
# con un volumen de datos vacio).
#
# Recorre infra/docker/init-db/sql/<caso>/*.sql en orden alfabetico dentro
# de cada carpeta de caso, y ejecuta cada archivo con psql. Agregar un
# caso nuevo (retail, fintech, salud, manufactura) es tan simple como
# crear su propia carpeta sql/<caso>/ -- este script no necesita cambios.
set -e

echo "== Inicializando la bodega de datos del curso (raw/staging/curated por caso) =="

for dir in /docker-entrypoint-initdb.d/sql/*/; do
    [ -d "$dir" ] || continue
    caso=$(basename "$dir")
    echo "-- Caso: $caso --"
    for f in "$dir"*.sql; do
        [ -e "$f" ] || continue
        echo "   ejecutando $(basename "$f")"
        psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -f "$f"
    done
done

echo "== Bodega de datos inicializada =="
