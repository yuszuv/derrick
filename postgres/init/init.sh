#!/bin/bash

set -e
set -u

DATABASES=(
)

EXTENSIONS=(
  hstore
  postgis
  postgis_topology
)

function create_database() {
	local database=$1
	echo " creating database '$database'"
	psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-EOSQL
	    CREATE USER $database;
	    CREATE DATABASE $database;
	    GRANT ALL PRIVILEGES ON DATABASE $database TO $database;
EOSQL
}

function create_extension() {
	local database=$1
	local extension=$2
	echo " installing extension '$extension' on '$database'"
	psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$database" <<-EOSQL
	    CREATE EXTENSION IF NOT EXISTS $extension;
EOSQL
}

if [ ${#DATABASES[@]} -gt 0 ]; then
	echo "Creating databases for local development"
	for db in "${DATABASES[@]}" ; do
		create_database $db
	done
fi

if [ ${#EXTENSIONS[@]} -gt 0 ]; then
	echo "Installing extensions for local development"
	for db in "${DATABASES[@]}" ; do
		for ext in "${EXTENSIONS[@]}" ; do
			create_extension $db $ext
		done
	done
fi
