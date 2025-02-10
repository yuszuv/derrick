# Docker stack for developing AustauschKompass projects

## Motivation

There are so many repos, services, api, whatever at Austauschkompass, each requiring a set up database connection (or some other service). So normally you could bind the database ports differently for each project, but more naturally it would be to just have different hostnames for each service. Since using docker also let's you easily choose a specific version of a service, it would be cool to have docker services for that, so that I just can run `docker compose up -d` when I switch to the project und then I'm set up to develop.

## Overview

This repo provides two services

* [Traefik](https://doc.traefik.io/traefik/), a reverse proxy that maps all incoming requests to the corresponding service (a specific postgres instance e.g.). It comes with a dashboard at `http://localhost:8080`
* [Mailcatcher](https://github.com/sj26/mailcatcher), a tool to intercept email locally with a dashboard at `http://mailcatcher.localhost`

The setup also defines a network `ak_development` to which all services are connected and get their DNS names through it.


## Setup

You have to generate a valid certificate for the domain, where you want to run you services. To do this, you can use [`mkcert`](https://words.filippo.io/mkcert-valid-https-certificates-for-localhost/). To generate certificates for `localhost`, you have to:

```bash
mkcert -install
mkcert -cert-file certs/local-cert.pem -key-file certs/local-key.pem "*.localhost"  
```

## Usage

If have this started with `docker compose up`, you could add a service to this network by adding labels to a docker container. For example, a `docker-compose.yml` that starts a postgres instance and a redis instance you could have the following `docker-compose.yml`

```yml
services:
  postgres:
    image: postgres:14.5
    labels:
      - traefik.enable=true
      - traefik.tcp.routers.postgres-sch-net.rule=HostSNI(`postgres-14-5.localhost`)
      - traefik.tcp.routers.postgres-sch-net.tls=true
      - traefik.tcp.routers.postgres-sch-net.entrypoints=postgres
    networks:
      - ak_development
    ...other setup

  redis:
    image: redis:7.4
    labels:
      - traefik.enable=true
      - traefik.tcp.routers.redis-sch-net.rule=HostSNI(`redis-7-4.localhost`)
      - traefik.tcp.routers.redis-sch-net.tls=true
      - traefik.tcp.routers.redis-sch-net.entrypoints=redis
    networks:
      - ak_development
    ...other setup

networks:
  ak_development:
    external: true

```

## GOTCHAs

* Database connections randomly freezes, most likely due to the comination of SSL and localhost

## Source/Links/Futher reading

https://github.com/Heziode/traefik-v2-https-ssl-localhost
