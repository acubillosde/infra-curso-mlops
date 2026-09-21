# CI/CD del curso

GitHub solo ejecuta workflows ubicados en `.github/workflows/`, por lo que
la plantilla base vive ahi:

- **[.github/workflows/ci-modelo.yml](../../.github/workflows/ci-modelo.yml)**

Este archivo es el punto de partida para los labs de CI/CD del curso
(ver `04-stack-tecnico`). Cada lab lo copia (o lo extiende) agregando pasos
concretos de entrenamiento, registro en MLflow y validacion de metricas
antes de aprobar un PR.

Esta carpeta (`infra/github-actions/`) concentra la documentacion y
variantes de referencia del workflow; el archivo que GitHub realmente
ejecuta siempre debe estar en `.github/workflows/`.
