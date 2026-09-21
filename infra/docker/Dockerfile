# Imagen base reutilizable para todos los labs del curso de MLOps.
# Cada lab puede extenderla (FROM curso-mlops-base:latest) y agregar
# sus propias dependencias puntuales.

FROM python:3.11-slim

LABEL maintainer="Curso MLOps"
LABEL description="Imagen base para los labs del curso de MLOps (Python 3.11 + stack comun de ML)"

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        git \
        curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace

COPY requirements.txt .
RUN pip install --upgrade pip && pip install -r requirements.txt

COPY . .

CMD ["bash"]
