# derrick — shared local dev stack

Provides containerized infrastructure services for local development. Individual projects connect to this stack instead of managing their own databases, queues, and mail.

> **Security note:** This stack runs with no authentication (PostgreSQL uses trust auth, Traefik dashboard is open) and is intended **exclusively for `localhost` development**. Do not expose it to a network.

## Prerequisites

Run the setup script once after cloning:

```bash
cp .env.example .env   # fill in credentials
./setup.sh             # creates the dev_stack Docker network
```

## Services

### Always-on

| Service | URL / Port | Purpose |
|---|---|---|
| [Traefik](https://doc.traefik.io/traefik/) | `traefik.localhost` | Reverse proxy + dashboard |
| [Mailcatcher](https://github.com/sj26/mailcatcher) | `mailcatcher.localhost` · SMTP `:1025` | Catches outgoing mail in development |
| [PostgreSQL](https://registry.hub.docker.com/r/postgis/postgis) + PostGIS | `127.0.0.1:5432` | Relational DB with spatial extensions (`hstore`, `postgis`, `postgis_topology`) |
| [MariaDB](https://hub.docker.com/_/mariadb) | `127.0.0.1:3306` | MySQL-compatible DB |
| [Redis](https://hub.docker.com/_/redis) | `127.0.0.1:6379` | Key-value store / cache |
| [Faktory](https://github.com/contribsys/faktory) | `faktory.localhost` · API `:7419` | Background job queue |
| [MinIO](https://min.io/) | `127.0.0.1:9000` · Console `:9001` | S3-compatible object storage |
| [Ollama](https://ollama.com/) | `127.0.0.1:11434` | Local LLM inference |

### Profile: `geo`

GIS services for spatial development and QGIS workflows:

| Service | URL | Purpose |
|---|---|---|
| [JupyterLab](https://jupyter.org/) | `jupyter.localhost` | Notebooks with scipy/pandas; connects to PostGIS |
| [PgAdmin 4](https://www.pgadmin.org/) | `pgadmin.localhost` | PostGIS GUI, geometry viewer (admin@localhost / admin) |
| [GeoServer](https://geoserver.org/) | `geoserver.localhost` | Publishes PostGIS tables as WMS/WFS for QGIS |
| [Martin](https://maplibre.org/martin/) | `martin.localhost` | Vector tile server, auto-discovers PostGIS geometry columns |

### Profile: `cms` / `crm` / `images`

| Service | URL | Purpose |
|---|---|---|
| [ImgProxy](https://imgproxy.net/) | `imgproxy.localhost` | On-the-fly image processing |

### Profile: `ai-image`

Stable Diffusion inference backend for apps that want to generate images locally on CPU:

| Service | URL | Purpose |
|---|---|---|
| [ComfyUI](https://github.com/comfyanonymous/ComfyUI) (CPU) | `comfyui.localhost` | SDXL + LoRA inference. Expect several minutes per image on CPU |

```bash
docker compose --profile ai-image up -d comfyui
```

Put `sd_xl_base_1.0.safetensors` into the `comfyui_models` volume under `checkpoints/`, and LoRA files under `loras/`. For GPU inference deploy ComfyUI on a GPU host via the `comfyui` role in `~/137/bmeise`.

Apps using this backend (e.g. [`~/137/spielwiese/aljaffee`](../spielwiese/aljaffee)) join the `dev_stack` network and reach ComfyUI at `http://comfyui:8188`.

## Usage

```bash
# Start all always-on services:
docker compose up -d

# Start a specific service:
docker compose up -d postgres redis

# Start with GIS services:
docker compose --profile geo up -d

# Stop everything:
docker compose down

# Reset all data (drops volumes):
docker compose down -v
```

### Maintenance

```bash
# Show running containers and their status:
docker compose ps

# Follow logs for all services:
docker compose logs -f

# Follow logs for a specific service:
docker compose logs -f postgres

# Open a psql shell:
docker compose exec postgres psql -U $USER

# Open a Redis CLI:
docker compose exec redis redis-cli

# Restart a single service:
docker compose restart postgres

# Pull latest images (then recreate):
docker compose pull
docker compose up -d

# List volumes:
docker volume ls | grep derrick

# Inspect disk usage:
docker system df
```

### Connecting a project

In a project like `postgis`, point services at the running stack:

```bash
# PostgreSQL
DATABASE_URL=postgresql://$USER@127.0.0.1:5432/postgis_development

# Redis
REDIS_URL=redis://127.0.0.1:6379

# SMTP (Mailcatcher)
SMTP_HOST=127.0.0.1
SMTP_PORT=1025
```

The project's app container should join the `dev_stack` network to use DNS names (`postgres`, `redis`, `mailcatcher`) instead of host ports.

## PostgreSQL databases

Databases are provisioned at first startup via `postgres/init/init.sh`. Each project gets a `_development` and `_test` database. All databases have `hstore`, `postgis`, and `postgis_topology` installed.

To add a new project database, append to the `DATABASES` array in `postgres/init/init.sh` and recreate the container:

```bash
docker compose rm -sf postgres && docker compose up -d postgres
```

> Note: init scripts only run on an empty data directory. Use `docker compose down -v` to fully reset.

---

Named after [Derrick](https://www.derrick-fanclub.de/der-zeichentrickfilm/index.html), the beloved German detective series. There is [an animated film](https://www.derrick-fanclub.de/der-zeichentrickfilm/index.html) where backup singers keep getting murdered during a song contest. Rated 6+.

## Data persistence

Each service stores data in a named Docker volume (`postgres_data`, `redis_data`, etc.). Volumes survive `docker compose down` but are removed by `docker compose down -v`.
