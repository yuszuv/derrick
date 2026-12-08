# derrick - shared local dev stack

Containerized infrastructure for local development. Individual projects connect to this stack instead of each managing their own databases, queues, mail sink, object storage, AI backends, or GIS tools.

> **Security note:** This stack runs with development defaults and little or no authentication, for example PostgreSQL trust auth and an open Traefik dashboard. Every published port is bound to `127.0.0.1`, so nothing is reachable from the network. Keep it that way: publish new ports as `127.0.0.1:<port>:<port>`, never as `<port>:<port>`.

## Quick Start

Run the setup script once after cloning:

```bash
cp .env.example .env   # fill in credentials
./setup.sh             # creates the dev_stack Docker network
```

Start the core stack:

```bash
docker compose up -d
```

Start optional infrastructure by enabling profiles:

```bash
docker compose --profile media up -d
docker compose --profile geo --profile science up -d
docker compose --profile ai up -d
```

Stop everything:

```bash
docker compose down
```

## Service Groups

### Core

Core services are started by `docker compose up -d`.

| Service | URL / Port | Purpose |
|---|---|---|
| [Traefik](https://doc.traefik.io/traefik/) | `traefik.localhost` · dashboard `127.0.0.1:8080` | Reverse proxy + dashboard |
| [PostgreSQL](https://registry.hub.docker.com/r/postgis/postgis) 18 + PostGIS 3.7 | `127.0.0.1:5432` | Relational DB with spatial extensions (`hstore`, `postgis`, `postgis_topology`) and the loaders `shp2pgsql`, `pgsql2shp`, `raster2pgsql` |
| [MariaDB](https://hub.docker.com/_/mariadb) | `127.0.0.1:3306` | MySQL-compatible DB |
| [Redis](https://hub.docker.com/_/redis) | `127.0.0.1:6379` | Key-value store / cache |

### Optional Profiles

Docker Compose profiles keep the default stack small. Services with a `profiles` entry are skipped by `docker compose up -d` and only start when their profile is enabled. This lets each project opt into the extra infrastructure it needs without running every database, queue, AI backend, and GIS tool all the time.

| Profile | Services | Purpose |
|---|---|---|
| `mail` | Mailcatcher | SMTP sink for development mail |
| `jobs` | Faktory | Background job queue |
| `s3` | MinIO | S3-compatible object storage |
| `media` | MinIO, ImgProxy | Local object storage plus on-the-fly image processing |
| `science` | JupyterLab | Scientific notebooks with scipy/pandas |
| `geo` | PgAdmin, GeoServer, Martin | GIS, PostGIS inspection and map services |
| `ai` | Ollama, ComfyUI | Local text and image-generation backends |
| `graph` | Neo4j instances | Graph database services |
| `debug` | whoami | Reverse-proxy smoke test |

Profiles can be combined:

```bash
docker compose --profile s3 --profile ai --profile mail up -d
```

## Profile Details

### Mail

```bash
docker compose --profile mail up -d
```

| Service | URL / Port | Purpose |
|---|---|---|
| [Mailcatcher](https://github.com/sj26/mailcatcher) | `mailcatcher.localhost` · SMTP `127.0.0.1:1025` | Catches outgoing development mail |

### Jobs

```bash
docker compose --profile jobs up -d
```

| Service | URL / Port | Purpose |
|---|---|---|
| [Faktory](https://github.com/contribsys/faktory) | `faktory.localhost` · API `127.0.0.1:7419` | Background job queue |

### Object Storage And Media

Use `s3` when you only need object storage. Use `media` when you also need transformed image delivery through ImgProxy.

```bash
docker compose --profile s3 up -d
docker compose --profile media up -d
```

| Service | URL / Port | Purpose |
|---|---|---|
| [MinIO](https://min.io/) | `127.0.0.1:9000` · Console `127.0.0.1:9001` | S3-compatible object storage |
| [ImgProxy](https://imgproxy.net/) | `imgproxy.localhost` | On-the-fly image processing |

### Science

```bash
docker compose --profile science up -d
```

| Service | URL | Purpose |
|---|---|---|
| [JupyterLab](https://jupyter.org/) | `jupyter.localhost` | Notebooks with scipy/pandas; connects to PostGIS |

### Geo

GIS services for spatial development and QGIS workflows:

```bash
docker compose --profile geo up -d
```

| Service | URL | Purpose |
|---|---|---|
| [PgAdmin 4](https://www.pgadmin.org/) | `pgadmin.localhost` | PostGIS GUI, geometry viewer (admin@localhost / admin) |
| [GeoServer](https://geoserver.org/) | `geoserver.localhost` | Publishes PostGIS tables as WMS/WFS for QGIS |
| [Martin](https://maplibre.org/martin/) 2.1 | `martin.localhost` | Vector tile server, auto-discovers PostGIS geometry columns |

Use `--profile geo --profile science` when GIS work also needs notebooks.

#### Martin

Martin serves the tables with geometry columns in the `public` schema of one derrick database, set by `MARTIN_DATABASE` in `.env` (default `postgres`, which `init.sh` gives PostGIS). The database must have PostGIS, or Martin stops at startup. To switch:

```bash
MARTIN_DATABASE=reiz_development docker compose --profile geo up -d martin
curl http://martin.localhost/catalog
```

`martin.localhost` shows Martin's web UI; `/catalog` lists the sources, `/{source}/{z}/{x}/{y}` serves tiles. The configuration is `martin/martin.yaml`, mounted read-only. Martin 2 changed a few things against 1.x (see the [migration guide](https://maplibre.org/martin/migration-guide/)):

- Image tags have no `v`: `ghcr.io/maplibre/martin:2.1.0`.
- Martin no longer reads `DATABASE_URL` by itself; `martin.yaml` picks it up as `${DATABASE_URL}`.
- The image has no shell and runs as uid 65532. Its built-in healthcheck is `martin health`, and Traefik routes to Martin only once it is healthy.
- The web UI is served to loopback clients only by default; `--webui enable-for-all` opens it to requests through Traefik.

Martin also builds map glyphs (font PBFs for MapLibre labels) from the fonts in `martin/fonts/`. The repo carries the static OTFs of [Source Sans 3](https://github.com/adobe-fonts/source-sans) 3.052 under the SIL Open Font License (`martin/fonts/SourceSans3/LICENSE.md`). A font's name is its family and style, as `/catalog` lists them under `fonts`:

```bash
curl -I "http://martin.localhost/font/Source%20Sans%203%20Regular/0-255"
```

In a MapLibre style, point `glyphs` at `http://martin.localhost/font/{fontstack}/{range}` and use `"text-font": ["Source Sans 3 Semibold"]`. A list of several fonts is a stack, and each glyph comes from the first font that has it. To add a font, drop its `.otf`, `.ttf` or `.ttc` with its license into its own folder under `martin/fonts/` and run `docker compose restart martin`.

#### Martin And The Hanfpartie Database

The Hanfpartie runs its own PostGIS in its own Compose project `hanfpartie` (service `db`), published on `127.0.0.1:5433` only, which containers cannot reach. Martin reaches it over the Hanfpartie's Docker network `hanfpartie_default` instead. That lives in a separate file, `docker-compose.hanfpartie.yml`, which is used only when it is named, so derrick itself never needs the Hanfpartie:

```bash
# start the Hanfpartie database first (in its repo: docker compose up -d db)
docker compose -f docker-compose.yml -f docker-compose.hanfpartie.yml --profile geo up -d martin
curl http://martin.localhost/catalog   # hanfpartie.districts, hanfpartie.locations, ...
```

- The override switches Martin to `martin/martin-hanfpartie.yaml`, which has both connections. Martin takes one config file, so its derrick part repeats `martin.yaml`; keep the two in step.
- Hanfpartie sources are named `hanfpartie.<table>`, e.g. `http://martin.localhost/hanfpartie.districts/{z}/{x}/{y}`.
- `HANFPARTIE_DATABASE` in `.env` picks the database (default `hanfpartie_development`). A worktree has its own, e.g. `hanfpartie_development_feat_durchstich`. User and password default to the Hanfpartie's `postgres`/`postgres` and are set by `HANFPARTIE_PGUSER` and `HANFPARTIE_PGPASSWORD`.
- Do not add the file to `COMPOSE_FILE` in `.env`: then every `docker compose up` in derrick needs the Hanfpartie network and fails with `network hanfpartie_default declared as external, but could not be found` while the Hanfpartie is down.
- Martin holds on to the network while it is attached. A `docker compose down` in the Hanfpartie cannot remove it then (`has active endpoints`). Stop Martin first, or go back to plain derrick with `docker compose --profile geo up -d martin`. After the Hanfpartie network was recreated, run the command with the override again.

### AI

Local AI backends for text generation and image generation.

```bash
# Start Ollama and ComfyUI
docker compose --profile ai up -d

# Start only Ollama
docker compose --profile ai up -d ollama

# Pull a model, for example Qwen 3 8B
docker compose exec ollama ollama pull qwen3:8b

# Chat with the model
docker compose exec ollama ollama run qwen3:8b
```

Text generation runs through Ollama. The stack runs one Ollama server; models are pulled explicitly into the shared `ollama_data` volume.

Useful model commands:

```bash
# List downloaded models
docker compose exec ollama ollama ls

# Show currently loaded models
docker compose exec ollama ollama ps

# Pull additional models
docker compose exec ollama ollama pull qwen3-coder
docker compose exec ollama ollama pull qwen3:14b

# Remove a model
docker compose exec ollama ollama rm qwen3:8b
```

Model selection guide:

| Model | Use when |
|---|---|
| `qwen3:4b` | You want a small, fast model for quick local tests or limited hardware. |
| `qwen3:8b` | You want a good default for everyday chat, summaries, translation, and light coding. |
| `qwen3:14b` | You can spend more RAM/VRAM for better answers without jumping to workstation-size models. |
| `qwen3:30b` | You need stronger reasoning or long-context work and have enough local memory. |
| `qwen3-coder` | You mainly use the model for code, repository understanding, or coding-agent workflows. |

Pick the smallest model that is good enough for the task. Larger models usually improve quality, but cost more disk, memory, and latency. Check Ollama's [Qwen3 library page](https://ollama.com/library/qwen3) and [Qwen3-Coder page](https://ollama.com/library/qwen3-coder) for current sizes, context windows, and available tags before pulling a new model.

Apps on the `dev_stack` network reach Ollama at `http://ollama:11434`; host tools use `http://127.0.0.1:11434`.

Image generation runs through ComfyUI as a Stable Diffusion backend on CPU.

| Service | URL | Purpose |
|---|---|---|
| [ComfyUI](https://github.com/comfyanonymous/ComfyUI) (CPU) | `comfyui.localhost` | SDXL + LoRA inference. Expect several minutes per image on CPU |

Put `sd_xl_base_1.0.safetensors` into the `comfyui_models` volume under `checkpoints/`, and LoRA files under `loras/`. For GPU inference deploy ComfyUI on a GPU host via the `comfyui` role in `~/137/bmeise`.

Apps using this backend join the `dev_stack` network and reach ComfyUI at `http://comfyui:8188`.

### Graph

```bash
docker compose --profile graph up -d
```

| Service | URL / Port | Purpose |
|---|---|---|
| Neo4j achtzehnvierzig | `neo4j-achtzehnvierzig.localhost` · Bolt `127.0.0.1:7687` | Graph database with APOC and Graph Data Science |
| Neo4j AFN | `neo4j-afn.localhost` · Bolt `127.0.0.1:7688` | Graph database with APOC and Graph Data Science |

### Debug

```bash
docker compose --profile debug up -d
```

| Service | URL | Purpose |
|---|---|---|
| whoami | `whoami.localhost` | Smoke-test Traefik routing |

## Connecting Projects

Host-based projects can use localhost ports:

```bash
# PostgreSQL
DATABASE_URL=postgresql://$USER@127.0.0.1:5432/postgis_development

# Redis
REDIS_URL=redis://127.0.0.1:6379

# SMTP via Mailcatcher
SMTP_HOST=127.0.0.1
SMTP_PORT=1025

# Ollama
OLLAMA_HOST=http://127.0.0.1:11434
```

Containerized projects should join the shared `dev_stack` Docker network and use service DNS names such as `postgres`, `redis`, `mailcatcher`, `minio`, `ollama`, or `comfyui` instead of host ports.

## Host Apps Behind Traefik

Apps that run on the host (`bin/dev`, `rails s`, `hanami dev`) get a name through Traefik's file provider in `traefik/dynamic_conf.yml`:

| Host | Goes to |
|---|---|
| `<app>.localhost` | the main checkout, on the app's default port |
| `<branch>.<app>.localhost` | a worktree, on its own port |

`<branch>` is the branch name in lowercase with `/` turned into `-`: `feat/durchstich` becomes `feat-durchstich.hanfpartie.localhost`. Example entry: `hanfpartie.localhost` → port 3000.

Traefik runs in a container and reaches the host as `host.docker.internal`, which resolves to `172.17.0.1` (the `docker0` bridge). **A server bound to `127.0.0.1` only is not reachable from there**, so the app has to listen on `172.17.0.1` as well. Do not bind `0.0.0.0` instead: that opens the app to the network. For Puma, one line in `config/puma.rb` next to `port`:

```ruby
port ENV.fetch("PORT", 3000)
bind "tcp://#{ENV["EXTRA_BIND_HOST"]}:#{ENV.fetch("PORT", 3000)}" if ENV["EXTRA_BIND_HOST"]
```

and start it with `EXTRA_BIND_HOST=172.17.0.1 bin/dev`; Puma then listens on `127.0.0.1`, `[::1]` and `172.17.0.1`. The Docker daemon has to be running, otherwise `docker0` is missing and the bind fails. Rails allows `*.localhost` hosts in development by default.

To add an app or a worktree, add a router and a service to `traefik/dynamic_conf.yml`; Traefik picks the change up within seconds, no restart:

```yaml
http:
  routers:
    feat-durchstich-hanfpartie:
      rule: Host(`feat-durchstich.hanfpartie.localhost`)
      entryPoints: [web]
      service: feat-durchstich-hanfpartie
  services:
    feat-durchstich-hanfpartie:
      loadBalancer:
        servers:
          - url: http://host.docker.internal:3001
```

Start the worktree with `PORT=3001 EXTRA_BIND_HOST=172.17.0.1 bin/dev`. Check the route with `curl -I http://feat-durchstich.hanfpartie.localhost/` or in the dashboard at `http://127.0.0.1:8080`, where it shows up as `feat-durchstich-hanfpartie@file`. Remove the entry when the worktree goes.

## PostgreSQL Databases

Databases are provisioned at first startup via `postgres/init/init.sh`. The list mirrors the databases that actually exist; keep it in step when a project creates its own with `bin/rails db:create`. On a fresh volume `init.sh` installs `hstore`, `postgis`, and `postgis_topology` in every database it creates; restored or app-created databases keep only the extensions their migrations enable.

To add a new project database, append to the `DATABASES` array in `postgres/init/init.sh` and recreate the container:

```bash
docker compose rm -sf postgres
docker compose up -d postgres
```

Init scripts only run on an empty data directory. Use `docker compose down -v` to fully reset.

### Image And Loaders

`postgres/Dockerfile` builds `derrick-postgres:18-3.7` from `postgis/postgis:18-3.7` and adds the `postgis` package, pinned to the version of the extension package in the image. That brings `shp2pgsql`, `pgsql2shp` and `raster2pgsql`:

```bash
# shapefile in the current directory; the loader runs in a throwaway container
docker compose run --rm --no-deps -v "$PWD:/data:ro" -w /data postgres \
  shp2pgsql -s 25833 districts.shp public.districts | psql -h 127.0.0.1 -U $USER mydb_development
```

To move to a new PostGIS release, change the `FROM` line and the `image:` tag in `docker-compose.yml`, then `docker compose up -d --build postgres`. A new PostgreSQL major version needs a dump, a fresh volume and a restore, as done for 17 → 18 in December 2026:

1. Dump every database with `pg_dump -Fc` (not only those in `init.sh`; Rails creates its own) and count rows per table.
2. Point the service at a new volume; `init.sh` runs on it.
3. Per database `dropdb`, then `pg_restore --create --exit-on-error`, so each database comes back with exactly its old extensions rather than the ones `init.sh` installs.
4. Compare the row counts.

The PostgreSQL 17 data is still in the volume `derrick_postgres_data`; remove it with `docker volume rm derrick_postgres_data` once nothing is missing.

## Operations

```bash
# Show running containers and their status
docker compose ps

# Follow logs for all services
docker compose logs -f

# Follow logs for a specific service
docker compose logs -f postgres

# Open a psql shell
docker compose exec postgres psql -U $USER

# Open a Redis CLI
docker compose exec redis redis-cli

# Restart a single service
docker compose restart postgres

# Pull latest images, then recreate containers
docker compose pull
docker compose up -d

# Inspect disk usage
docker system df
```

## Data Persistence

Each service stores data in a named Docker volume, for example `postgres18_data`, `redis_data`, `minio_data`, or `ollama_data`. Volumes survive `docker compose down` but are removed by:

```bash
docker compose down -v
```

List stack volumes:

```bash
docker volume ls | grep derrick
```

---

Named after [Derrick](https://www.derrick-fanclub.de/der-zeichentrickfilm/index.html), the German detective series. There is [an animated film](https://www.derrick-fanclub.de/der-zeichentrickfilm/index.html) about a song contest mystery. Rated 6+.
