#!/bin/bash

set -e
set -u

DATABASES=(
  afn_development
  gnazgnar_development
  gnazgnar_test
  gruene_seiten_development
  gruene_seiten_test
  reiz_development
  reiz_test
  schaekel_development
  schaekel_test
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

for db in "${DATABASES[@]}" ; do
	create_database $db
	for ext in "${EXTENSIONS[@]}" ; do
		create_extension $db $ext
	done
done

# The default database gets PostGIS too, so Martin (geo profile) can start on it.
create_extension postgres postgis
