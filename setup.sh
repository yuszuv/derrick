#!/usr/bin/env bash
set -e

# Create the shared Docker network if it doesn't exist
if ! docker network inspect sterni_development >/dev/null 2>&1; then
  echo "Creating Docker network sterni_development..."
  docker network create sterni_development
else
  echo "Network sterni_development already exists."
fi

# Create local directories that are bind-mounted but gitignored
mkdir -p notebooks
mkdir -p martin

echo "Done. Run 'docker compose up -d' to start services."
