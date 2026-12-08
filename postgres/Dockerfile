# PostGIS plus the loaders (shp2pgsql, pgsql2shp, raster2pgsql), which the stock image lacks.
# The postgis package is pinned to the version of the extension package in the image,
# so client tools and extension never drift apart.
FROM postgis/postgis:18-3.7

RUN apt-get update \
 && apt-get install -y --no-install-recommends "postgis=$(dpkg-query -W -f='${Version}' postgresql-18-postgis-3)" \
 && rm -rf /var/lib/apt/lists/*
