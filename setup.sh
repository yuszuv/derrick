#!/usr/bin/env bash
set -e

# Create the shared Docker network if it doesn't exist
if ! docker network inspect dev_stack >/dev/null 2>&1; then
  echo "Creating Docker network dev_stack..."
  docker network create dev_stack
else
  echo "Network dev_stack already exists."
fi

# Create local directories that are bind-mounted but gitignored
mkdir -p notebooks
mkdir -p martin

echo "Done. Run 'docker compose up -d' to start services."
