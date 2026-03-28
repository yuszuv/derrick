Safely tear down the entire Docker stack, wipe all volumes, and bring it back up clean.

## Steps

1. Run `docker compose ps --format json` to show which services are currently running and their health status.
2. List all project volumes with `docker volume ls --filter name=soko_bahn` so the user can see exactly what data will be destroyed.
3. **Warn explicitly**: the following data will be permanently deleted:
   - All PostgreSQL databases and their contents
   - Redis cache
   - MinIO objects
   - Faktory job queue
   - Any other named volumes
4. Use AskUserQuestion to confirm before proceeding. Offer an escape hatch: suggest `pg_dumpall` if postgres data might be worth saving.
5. On confirmation:
   ```bash
   docker compose --profile geo --profile cms --profile crm --profile images down -v
   ```
6. Run `./setup.sh` to recreate the `sterni_development` network and local directories.
7. Ask whether to start with the default profile only or include `--profile geo`.
8. Start the stack accordingly:
   ```bash
   docker compose [--profile geo] up -d
   ```
9. Follow the postgres container logs briefly (`docker compose logs -f postgres`) until the healthcheck passes, confirming init scripts ran cleanly.
