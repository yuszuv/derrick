# Docker stack for developing AustauschKompass projects

## Motivation

This repo provides a handful of services that can be used to develop the projects of Austauschkompass.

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
* [ImgProxy](https://imgproxy.net/), a image processing server used to generate different versions of images
* [MinIO](https://min.io/), a (AWS compatible) S3 store, used for storing images

Every service stores it's data in a docker volume `${service_name}_data`.

The setup also defines a network `ak_development` to which all services are connected and get their DNS names through it.

## Usage

Run `docker compose up` (or `... -d` to daemonize) to start all services. You could also start selected services by `docker comopse up ${service_name}`. To stop services, run `docker compose stop` or `docker compose stop ${service_name}`.

We also make use of [docker profiles](https://docs.docker.com/compose/how-tos/profiles/) to selectively start services. At the moment, the `imgproxy` service has the profiles `cms`, `crm` and `images` assigned, so that service isn't started by default, but when running `docker compose --profile cms up`.
