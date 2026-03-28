#!/bin/bash

set -e
set -u

DATABASES=(
  sch_net_development
  sch_net_test
  sch_de_development
  sch_de_test
  ak_order_api_development
  ak_order_api_test
  sprachreisen_ratgeber_development
  sprachreisen_ratgeber_test
  ak_cms_api_development
  ak_cms_api_test
  sprr_development
  sprachreisen_test
  crm_api_development
  crm_api_test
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
