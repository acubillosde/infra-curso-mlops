# Gobernanza de accesos a la bodega de datos

Este documento explica **quién puede leer qué** en la bodega de datos
simulada (`infra/docker/init-db/`), y por qué esa frontera existe — no es
una restricción arbitraria de laboratorio, es la misma lógica de
separación de responsabilidades que ya viste en el RACI de cada caso de
`03-casos-harvard`, ahora aplicada a permisos reales de base de datos.

> **Estado de este documento:** cubre los cinco casos completos.

## El principio general

Cada caso tiene **dos roles de base de datos**, que corresponden a dos
personajes que ya conoces del caso:

| Rol de base de datos | Equivalente en el caso | Qué puede hacer |
|---|---|---|
| `data_steward_<caso>` | El rol técnico dueño del método (ej. Mateo en `caso-A-banca`) | Acceso completo a `raw_<caso>`, `staging_<caso>` y `curated_<caso>`. Es quien ejecuta el ETL y decide qué columnas se promueven a `curated`. |
| `data_scientist_<caso>` | El rol que tú ocupas en los labs de `04-stack-tecnico` | Lectura completa de `curated_<caso>`; lectura de **solo las columnas aprobadas** de `staging_<caso>`; **cero acceso** a `raw_<caso>`. |

La razón de que `data_scientist_<caso>` no toque `raw_<caso>` nunca no es
que el dato sea "peor" — es que `raw_<caso>` no ha pasado ningún control
de calidad ni de gobierno: nombres de campo opacos, posibles duplicados,
tipos de dato sin resolver. Trabajar directo contra `raw` sin ese
control es exactamente el tipo de atajo que un data steward existe para
evitar.

## Caso A — Banca

### Los tres esquemas

| Esquema | Contenido | Quién escribe | Quién lee |
|---|---|---|---|
| `raw_banca` | Extracción cruda del core bancario legacy (`raw_banca.core_creditos`). Nombres de campo opacos (`fld_042`, `fld_057`, `fld_089`), un campo de fecha en dos formatos mixtos, y posibles filas duplicadas por recargas de lote sin resolver. | `data_steward_banca` (vía el generador de datos, que simula la ingesta del sistema fuente) | Solo `data_steward_banca` |
| `staging_banca` | `staging_banca.creditos_staging` — deduplicada, con tipos y nombres correctos, pero con los nulos de `ratio_deuda_ingreso` **sin resolver** (decisión de negocio pendiente, no de limpieza técnica). | `data_steward_banca` (vía el ETL, `infra/etl-raw-a-curated/banca.sql`) | `data_steward_banca` (todas las columnas); `data_scientist_banca` (columnas aprobadas, ver abajo) |
| `curated_banca` | `curated_banca.creditos_features` — lista para feature engineering. | `data_steward_banca` (vía el mismo ETL) | `data_steward_banca` y `data_scientist_banca`, ambos con lectura completa |

### Qué columnas de `raw`/`staging` NO llegan a `curated`, y por qué

De las 21 columnas de negocio disponibles en `staging_banca`, `curated_banca`
expone 18. Estas tres quedan fuera, por decisión explícita del data
steward:

| Columna excluida | Por qué | ¿Dónde sigue disponible? |
|---|---|---|
| `genero` | Variable sensible: riesgo de que un modelo la use (directa o indirectamente) para discriminar. La política de gobierno de datos del banco no la expone por defecto a feature engineering. | `staging_banca`, solo con acceso solicitado (ver procedimiento abajo) |
| `region` | Proxy geográfico de discriminación — el mismo tipo de riesgo que `genero`, por una vía indirecta (ver Acto IV de `caso-A-banca` sobre cómo el `tipo_empleo` ya captura buena parte del sesgo real; `region` es un segundo vector potencial que el steward decidió no exponer por defecto). | `staging_banca`, solo con acceso solicitado |
| `fecha_solicitud` | No es una variable sensible — se excluye porque no aporta valor de modelado más allá de `periodo`, que ya captura la granularidad temporal relevante para el caso. Es una decisión de "ruido para el feature store", no de riesgo. | `staging_banca`, sin restricción de columna (cualquiera con acceso a staging la ve) |

**Nota importante:** `tipo_empleo` — la variable que el Acto IV de
`caso-A-banca` identifica como el vector de sesgo *real* del caso (no
`genero`, ver Exhibit 1 y 2) — **sí está en `curated_banca`**. Excluir
una variable sensible obvia (`genero`) de la capa por defecto no
resuelve el sesgo del caso; el sesgo real vive en una variable de
negocio legítima que nadie tendría motivo para excluir. Esta es, de
hecho, la misma tensión que vas a auditar en el lab técnico del caso —
la gobernanza de acceso a columnas y la auditoría de sesgo del modelo
son dos controles distintos, y ninguno sustituye al otro.

### Cómo solicitar acceso a una columna restringida

Si tu análisis requiere `genero` o `region` de `staging_banca` — por
ejemplo, para replicar el control de paridad de género del Exhibit 1 de
`caso-A-banca`, o para auditar un posible efecto geográfico — el
procedimiento (simulado, pero con el comando real que un data steward
ejecutaría) es:

1. **Solicitud documentada.** Envía a quien tenga el rol de data steward
   en tu equipo (en un curso real, tu docente o un compañero asignado a
   ese rol) una justificación breve: qué columna necesitas, para qué
   análisis específico, y por cuánto tiempo. Esto es exactamente el tipo
   de solicitud que, en `caso-A-banca`, pasaría por el RACI del "Comité
   de Riesgo de Modelo" antes de otorgarse — el acceso a datos sensibles
   no se concede solo porque la tecnología lo permite.
2. **El data steward evalúa y, si aprueba, ejecuta:**

   ```sql
   -- Ejemplo: otorgar acceso temporal a `genero` para una auditoría de
   -- paridad específica.
   GRANT SELECT (genero) ON staging_banca.creditos_staging TO data_scientist_banca;
   ```

3. **Revocación cuando el análisis termina** (buena práctica de
   gobierno, no solo teoría):

   ```sql
   REVOKE SELECT (genero) ON staging_banca.creditos_staging FROM data_scientist_banca;
   ```

Si tu curso corre en modo colaborativo (varios estudiantes comparten el
mismo rol `data_scientist_banca`), coordina con tu docente antes de
pedir una ampliación de acceso — afecta a todo el rol, no solo a tu
sesión.

### Conectarte con cada rol

Ver `infra/docker/.env.example` para las variables de entorno. Desde tu
máquina (con el stack de `infra/docker` arriba):

```bash
# Como data scientist (el rol que usan los labs y notebooks del estudiante)
psql "postgresql://data_scientist_banca:$DATA_SCIENTIST_BANCA_PASSWORD@localhost:5433/dw_curso_mlops"

# Como data steward (para ejecutar el ETL o administrar accesos)
psql "postgresql://data_steward_banca:$DATA_STEWARD_BANCA_PASSWORD@localhost:5433/dw_curso_mlops"
```

## Caso B — Retail

### Los tres esquemas

A diferencia de banca, retail tiene **tres tablas fuente** en `raw`
(interacciones, catálogo de productos, catálogo de usuarios — reflejan
tres sistemas reales distintos: e-commerce, catálogo, identidad). Se
mantienen separadas hasta `staging`; `curated` las une en una sola tabla
denormalizada (`curated_retail.interacciones_features`), que es la
fuente que Featureform usa como offline store.

| Esquema | Tablas | Quién lee |
|---|---|---|
| `raw_retail` | `interacciones_src`, `catalogo_productos_src`, `catalogo_usuarios_src` | Solo `data_steward_retail` |
| `staging_retail` | Las tres, ya limpias y normalizadas, sin unir | `data_steward_retail` (completo); `data_scientist_retail` (todas las columnas — no hay restricción de columna en este caso) |
| `curated_retail` | `interacciones_features` (unión de las tres) | `data_steward_retail` y `data_scientist_retail` |

### Qué se excluye y por qué

Retail **no tiene** el eje de sensibilidad demográfica que sí tiene
banca o salud en este dataset. La única exclusión de `curated` es
**metadata de ingestión** (`lote_origen`, `fecha_carga_batch`,
`id_registro` de `raw_retail.interacciones_src`) — nunca tuvo valor de
negocio, solo trazabilidad de la carga. Por esta razón, `staging_retail`
no tiene ninguna columna restringida por privilegio: `data_scientist_retail`
lee todas las columnas de negocio de las tres tablas de staging.

## Caso C — Fintech (fraude)

### Los tres esquemas

| Esquema | Tabla(s) | Quién lee |
|---|---|---|
| `raw_fintech` | `transacciones_src`, `catalogo_usuarios_src` | Solo `data_steward_fintech` |
| `staging_fintech` | `transacciones`, `catalogo_usuarios` — **incluye** `es_cuenta_riesgo` | `data_steward_fintech` (completo); `data_scientist_fintech` (todas las columnas EXCEPTO `es_cuenta_riesgo`) |
| `curated_fintech` | `transacciones_features` | `data_steward_fintech` y `data_scientist_fintech` |

### Qué se excluye y por qué

`es_cuenta_riesgo` es la exclusión más crítica de todo el curso, y **no
es una decisión de privacidad — es prevención de fuga de información
(data leakage)**. Esta columna se usó para *generar* el fraude sintético
(ver `datasets-sinteticos/fraude-fintech/data-dictionary.md`); en un
sistema real, esa señal no existiría de forma tan directa en el momento
de decidir. `04-stack-tecnico/lab-nivel2-cicd/src/comparar_challenger.py`
ya trae esta misma advertencia en un comentario de código — la
gobernanza de acceso y la disciplina de feature engineering se refuerzan
mutuamente aquí, no son controles independientes.

A diferencia de banca/salud, **no existe un procedimiento de "solicitar
acceso"** a `es_cuenta_riesgo` para modelado — es una restricción de
diseño de features, no una decisión de privacidad que se pueda levantar
caso por caso. Sí se preserva en `staging_fintech` porque el data
steward la necesita para auditar cómo se comporta el fraude sintético
generado, no para exponerla a ningún modelo.

## Caso D — Salud

### Los tres esquemas

| Esquema | Tabla | Quién lee |
|---|---|---|
| `raw_salud` | `egresos_src` | Solo `data_steward_salud` |
| `staging_salud` | `egresos` — incluye `nivel_socioeconomico` y `seguro_medico` | `data_steward_salud` (completo); `data_scientist_salud` (todas EXCEPTO esas dos) |
| `curated_salud` | `egresos_features` | `data_steward_salud` y `data_scientist_salud` |

### Qué se excluye y por qué — y qué NO se excluye

`nivel_socioeconomico` y `seguro_medico` quedan fuera de `curated_salud`
por defecto. Esta exclusión **no es genérica** — es exactamente el
mecanismo de sesgo que el Exhibit 2 de `caso-D-salud` identifica como el
más fuerte del caso (más que edad o género), mediado por
`tiene_seguimiento_ambulatorio_programado`.

Lo importante es lo que **no** se excluye: `edad` y `genero` — las
variables "obvias" que el comité médico del caso pregunta primero —
**sí están en curated**. Y `tiene_seguimiento_ambulatorio_programado`
— el mecanismo real del sesgo — **también está en curated**, porque es
un predictor clínico legítimo (ver Exhibit 3 del caso); lo que se
restringe es la variable sensible que lo *explica*, no el predictor en
sí. Un estudiante que solo audite `edad`/`genero` desde `curated_salud`
va a llegar a la misma conclusión superficial que el comité del caso —
solo quien pida acceso a `staging_salud` (ver procedimiento más abajo)
puede descubrir el mecanismo real, igual que en la narrativa del caso.

### Cómo solicitar acceso (mismo procedimiento que banca)

```sql
GRANT SELECT (nivel_socioeconomico, seguro_medico) ON staging_salud.egresos TO data_scientist_salud;
-- ... y al terminar el análisis:
REVOKE SELECT (nivel_socioeconomico, seguro_medico) ON staging_salud.egresos FROM data_scientist_salud;
```

En un curso real, esta solicitud debería pasar por el equivalente del
Comité de Ética/Calidad del RACI de `caso-D-salud` — no solo por el data
steward técnico.

## Caso E — Manufactura

### Arquitectura distinta: MinIO + Postgres

Este es el único caso donde `raw` **no vive completo en Postgres**. Las
lecturas de sensores (series de tiempo de alto volumen, ~43,200 filas
por generación) viven como objetos CSV en MinIO (bucket
`raw-manufactura`, un archivo por máquina) — Postgres solo guarda los
eventos de falla (estructurados, bajo volumen) y un catálogo de qué
objetos existen en MinIO y dónde. Ver
`infra/docker/init-db/sql/manufactura/01-schemas.sql` para el
razonamiento completo.

| Esquema | Contenido | Quién lee |
|---|---|---|
| `raw_manufactura` (Postgres) | `eventos_falla_src`, `catalogo_objetos_minio` (puntero a MinIO) | Solo `data_steward_manufactura` |
| MinIO (`raw-manufactura`) | Un CSV por máquina, con las lecturas de sensores | Solo el proceso de ETL (con las credenciales de `infra/docker/.env.example`) |
| `staging_manufactura` | `lecturas_sensores` (cargada desde MinIO, unidades ya corregidas), `eventos_falla` (deduplicada) | `data_steward_manufactura` (completo); `data_scientist_manufactura` (todas las columnas de `lecturas_sensores` EXCEPTO `tipo_falla`; `eventos_falla` completa) |
| `curated_manufactura` | `lecturas_features` (sin `tipo_falla`), `eventos_falla` | `data_steward_manufactura` y `data_scientist_manufactura` |

### Qué se excluye y por qué

`tipo_falla` se excluye de `curated_manufactura.lecturas_features` (y de
las columnas de `staging_manufactura.lecturas_sensores` visibles para
`data_scientist_manufactura`) por **riesgo de fuga de información**:
solo se conoce en el momento exacto de la falla, exactamente la política
anti-leakage que el plan analítico técnico de `caso-E-manufactura`
(Sprint 2) ya documenta. Esta es la tercera razón distinta de exclusión
que aparece en el curso — ni sensibilidad demográfica (banca, salud) ni
metadata de ingestión (retail), sino **disciplina de feature
engineering** — y, como en fintech, no tiene un procedimiento de
"solicitar acceso" para modelado: `tipo_falla` sigue disponible, sin
restricción, en la tabla separada `eventos_falla` (staging y curated),
que existe justamente para el análisis diagnóstico post-hoc que sí la
necesita.

## Resumen: los tres tipos de exclusión de `curated` que aparecen en el curso

| Tipo de exclusión | Casos donde aparece | ¿Tiene procedimiento de "solicitar acceso"? |
|---|---|---|
| Sensibilidad demográfica / proxy de discriminación | Banca (`genero`, `region`), Salud (`nivel_socioeconomico`, `seguro_medico`) | Sí — `GRANT`/`REVOKE` de columna, con justificación documentada |
| Metadata de ingestión / linaje | Los cinco casos (`lote_origen`, `fecha_carga_batch`, `id_registro`) | No aplica — nunca tuvo valor de negocio |
| Riesgo de fuga de información (leakage) | Fintech (`es_cuenta_riesgo`), Manufactura (`tipo_falla`) | No — es una restricción de diseño de features, no de privacidad |
