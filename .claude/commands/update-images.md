Check all pinned Docker image versions in `docker-compose.yml` against their current stable releases, then propose and apply updates.

## Steps

1. Read `docker-compose.yml` and extract every pinned image with its current tag.
2. For each image, use WebSearch or WebFetch to find the current stable release:
   - `postgis/postgis` → https://hub.docker.com/r/postgis/postgis/tags
   - `redis` → https://hub.docker.com/_/redis/tags
   - `mariadb` → https://hub.docker.com/_/mariadb/tags
   - `traefik` → https://github.com/traefik/traefik/releases
   - `ghcr.io/imgproxy/imgproxy` → https://github.com/imgproxy/imgproxy/releases
   - `ghcr.io/maplibre/martin` → https://github.com/maplibre/martin/releases
   - `docker.osgeo.org/geoserver` → https://github.com/geoserver/geoserver/releases
   - `quay.io/jupyter/scipy-notebook` → https://hub.docker.com/r/jupyter/scipy-notebook/tags
   - `dpage/pgadmin4` → https://hub.docker.com/r/dpage/pgadmin4/tags
   - `ollama/ollama` → https://github.com/ollama/ollama/releases
   - `quay.io/minio/minio` → https://github.com/minio/minio/releases
   - `contribsys/faktory` → https://github.com/contribsys/faktory/releases
3. Present a clear diff table:
   | Service | Current | Latest | Action |
   showing which images are up to date, which are behind, and which use `:latest` (flag as unpinned).
4. Ask the user which updates to apply.
5. Apply approved changes to `docker-compose.yml`.
6. Remind the user to run `docker compose pull && docker compose up -d` to activate the new images.
