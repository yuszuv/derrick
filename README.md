# Docker stack for developing AustauschKompass projects

## Motivation

There are so many repos, services, api, whatever at Austauschkompass, each requiring a set up database connection (or some other service). So normally you could bind the database ports differently for each project, but more naturally it would be to just have different hostnames for each service. Since using docker also let's you easily choose a specific version of a service, it would be cool to have docker services for that, so that I just can run `docker compose up -d` when I switch to the project und then I'm set up to develop.

## Overview

This repo provides serveral services

### Utilities

* [Traefik](https://doc.traefik.io/traefik/), a reverse proxy that maps all incoming requests to the corresponding service (a specific postgres instance e.g.). It comes with a dashboard at `http://localhost:8080`
* [Mailcatcher](https://github.com/sj26/mailcatcher), a tool to intercept email locally with a dashboard at `http://mailcatcher.localhost`

### Data persistence
* [Faktory](https://github.com/contribsys/faktory/), a background worker queue
* [PostgreSQL](https://hub.docker.com/_/postgres), a relational database with advanced features. It comes with an init script (`postgres/init/init.sh`), that installs the following extensions
  * `hstore`
* [Redis](https://hub.docker.com/_/redis), a key-value store

Every service stores it's data in a docker volume `${service_name}_data`.

The setup also defines a network `ak_development` to which all services are connected and get their DNS names through it.

## Usage

Run `docker compose up` (or `... -d` to daemonize) to start all services. You could also start selected services by `docker comopse up ${service_name}`. To stop services, run `docker compose stop` or `docker compose stop ${service_name}`.
