FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    mariadb-server \
    nano \
    curl \
 && rm -rf /var/lib/apt/lists/*

COPY tools/entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh

EXPOSE 3306

ENTRYPOINT ["/entrypoint.sh"]

