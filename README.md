# Análisis de Sueldos IT en Argentina (2024–2026)

**TP Final — Bootcamp 5.0 Data & Cloud — Grupo 2**

## Descripción del Proyecto

Este proyecto implementa un flujo completo de ingeniería y análisis de datos de extremo a extremo sobre las encuestas salariales de **OpenQube / Sysarmy** en Argentina (cuatro ediciones entre 2024 y 2026).

El objetivo de negocio es identificar y cuantificar qué variables (puesto, tecnología, modalidad, ubicación, nivel de dolarización) impactan más en los ingresos del sector IT, analizando los salarios en **pesos nominales**, **dólares** y **pesos reales** para evitar distorsiones por inflación y devaluación.

## Arquitectura

La solución corre en contenedores Docker orquestados con Docker Compose sobre una instancia **AWS EC2 (`t3.small`, 2 vCPU, 2 GB RAM, Amazon Linux 2023)**, conectados a través de la red interna `analytics-net`:

1. **`postgres-db` (`postgres:16`)**: Base de datos principal. Aloja tanto el modelo transaccional normalizado como el esquema analítico en **Modelo Estrella** (tablas de hechos y dimensiones). Monta `./dataset` en `/docker-entrypoint-initdb.d` para ejecutar automáticamente los scripts `.sql` en la primera inicialización.
2. **`pgadmin` (`dpage/pgadmin4:latest`)**: Interfaz web de administración para ejecutar scripts SQL, inspeccionar esquemas y validar el modelo estrella (puerto `8080`).
3. **`metabase` (`metabase/metabase:latest`)**: Herramienta de Business Intelligence conectada al esquema analítico de PostgreSQL para construir dashboards y KPIs (puerto `4000`). Configurada con `JAVA_OPTS="-Xmx1g"` y límite de memoria (`1280m`) para operar de forma estable en 2 GB de RAM.

## Estructura del Repositorio

```text
.
├── dataset/             # Carpeta para los scripts .sql (inicialización automática de Postgres)
├── .env.sample          # Plantilla de variables de entorno (sin credenciales reales)
├── .gitignore           # Exclusión de .env, archivos temporales y volúmenes locales
├── docker-compose.yml   # Definición de servicios, volúmenes, red y healthcheck
└── README.md            # Documentación del proyecto
```

## Cómo Levantar el Entorno

### 1. Clonar el repositorio

```bash
git clone https://github.com/KarmePz/Bootcamp_Devlights_Data_Cloud_Grupo2.git
cd Bootcamp_Devlights_Data_Cloud_Grupo2
```

### 2. Configurar las variables de entorno

Copiá la plantilla `.env.sample` a `.env` y editá las credenciales (usá contraseñas alfanuméricas sin símbolos especiales para evitar problemas de parseo):

```bash
cp .env.sample .env
nano .env
```

### 3. Levantar los contenedores

```bash
docker compose up -d
```

Verificá que los tres servicios estén activos y `postgres-db` figure como `healthy`:

```bash
docker compose ps
```

> **Nota sobre `dataset/`:** Los archivos `.sql` colocados en `dataset/` solo se ejecutan automáticamente si el volumen `postgres_data` está vacío (primer arranque). Si ya iniciaste la base antes de agregar los scripts, podés ejecutarlos manualmente desde pgAdmin o reiniciar el volumen con `docker compose down -v && docker compose up -d`.

### 4. Acceder a los servicios

Reemplazá `<IP_PUBLICA_EC2>` por la IP pública de tu instancia EC2 (o `localhost` si estás corriendo en local):

- **pgAdmin 4**: `http://<IP_PUBLICA_EC2>:8080`
  - Ingresá con `PGADMIN_DEFAULT_EMAIL` y `PGADMIN_DEFAULT_PASSWORD` definidos en `.env`.
  - Al registrar el servidor PostgreSQL dentro de pgAdmin, usá como **Host** el nombre del servicio: `postgres-db` y puerto `5432`.
- **Metabase**: `http://<IP_PUBLICA_EC2>:4000`
  - Completá el asistente inicial y conectá la base PostgreSQL usando como **Host** `postgres-db` y puerto `5432`.
