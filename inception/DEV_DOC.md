# Developer Documentation — Inception

## Project Structure

```
inception/
├── Makefile                          # Entry point — build, up, down, clean
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── secrets/                          # Passwords — gitignored, create manually
│   ├── db_root_password.txt
│   ├── db_password.txt
│   ├── wp_admin_pw.txt
│   ├── wp_user_pw.txt
│   └── wp_db_password.txt
└── srcs/
    ├── .env                          # Non-secret configuration variables
    ├── docker-compose.yml            # Service definitions
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── .dockerignore
        │   └── tools/
        │       └── entrypoint.sh     # DB init + start script
        ├── nginx/
        │   ├── Dockerfile
        │   ├── .dockerignore
        │   └── conf/
        │       └── nginx.conf        # NGINX server block template
        └── wordpress/
            ├── Dockerfile
            ├── (no .dockerignore)
            └── tools/
                └── setup.sh          # WP install + php-fpm start script
```

---

## Prerequisites

- Linux VM (required by subject)
- Docker Engine 20.10 or later (includes Compose v2 as `docker compose`)
- `make`
- Outbound internet access (WordPress Dockerfile downloads `wp-cli` at build time; `setup.sh` downloads WordPress core at first container start)

Verify your Docker version:
```bash
docker --version          # Docker Engine version
docker compose version    # Must be v2 (not docker-compose v1)
```

---

## Setting Up From Scratch

### 1. Clone the repository
```bash
git clone <repo_url> inception
cd inception
```

### 2. Create secrets files
These are gitignored and must be created manually every time the repo is cloned:
```bash
mkdir -p secrets
echo "StrongRootPass123!"  > secrets/db_root_password.txt
echo "DbUserPass456!"      > secrets/db_password.txt
echo "WpAdminPass789!"     > secrets/wp_admin_pw.txt
echo "WpUserPass321!"      > secrets/wp_user_pw.txt
echo "DbWpPass654!"        > secrets/wp_db_password.txt
```
Passwords in `db_password.txt` and `wp_db_password.txt` must match — both are the password for the `wpuser` MariaDB account that WordPress uses to connect.

### 3. Review `.env`
`srcs/.env` contains all non-secret configuration:
```bash
cat srcs/.env
```

Key variables:

| Variable | Purpose |
|----------|---------|
| `URL` | WordPress site URL |
| `WP_ADMIN_NAME` | Admin username (must not contain admin/Admin) |
| `WP_USERNAME` | Second WordPress user |
| `MARIADB_DATABASE` | Database name |
| `MARIADB_USER` | DB user WordPress connects as |
| `MARIADB_PORT` | MariaDB listening port (default 3306) |
| `WP_PORT` | PHP-FPM listening port (default 9000) |

### 4. Configure domain resolution
Add to `/etc/hosts` on the VM:
```
127.0.0.1  lwin.42.fr
```

### 5. Build and start
```bash
make build
```

---

## Build and Launch — How It Works

### `make build`
```makefile
mkdir -p /home/lwin/data/mariadb    # host dir for DB volume
mkdir -p /home/lwin/data/wordpress  # host dir for WP volume
docker compose -f srcs/docker-compose.yml up -d --build
```

The `--build` flag rebuilds all images even if they exist. Use this when Dockerfiles or scripts change.

### `make up`
```makefile
docker compose -f srcs/docker-compose.yml up -d --build
```

Same as `build` but skips directory creation (assumes they exist from a previous `make build`).

### Startup order
Docker Compose respects `depends_on`:
1. `mariadb` starts first
2. `wordpress` starts after `mariadb`
3. `nginx` starts after `wordpress`

WordPress's `setup.sh` additionally polls `wp db check` in a retry loop to wait until MariaDB is actually ready to accept connections before installing WordPress.

---

## Container Management Commands

### Status
```bash
docker compose -f srcs/docker-compose.yml ps
```

### Logs
```bash
docker compose -f srcs/docker-compose.yml logs -f           # all services
docker compose -f srcs/docker-compose.yml logs -f mariadb
docker compose -f srcs/docker-compose.yml logs -f wordpress
docker compose -f srcs/docker-compose.yml logs -f nginx
```

### Enter a running container
```bash
docker exec -it mariadb bash
docker exec -it wordpress bash
docker exec -it nginx bash
```

### Restart a single service
```bash
docker compose -f srcs/docker-compose.yml restart wordpress
```

### Rebuild a single service
```bash
docker compose -f srcs/docker-compose.yml up -d --build wordpress
```

---

## Volume Management

### List volumes
```bash
docker volume ls
```
You will see `inception-main_DB` and `inception-main_WordPress` (prefixed with the project directory name).

### Inspect a volume
```bash
docker volume inspect inception-main_DB
docker volume inspect inception-main_WordPress
```
The `Mountpoint` field will show the path inside Docker's storage. The actual data path on the host is set via `driver_opts.device` in `docker-compose.yml`:

| Volume | Host path |
|--------|-----------|
| `DB` | `/home/lwin/data/mariadb` |
| `WordPress` | `/home/lwin/data/wordpress` |

### View data directly on host
```bash
ls /home/lwin/data/mariadb/    # MariaDB data files
ls /home/lwin/data/wordpress/  # WordPress files including wp-config.php
```

### Remove volumes (destroys data)
```bash
make clean     # removes Docker volumes, keeps host directories
make fclean    # removes Docker volumes AND host directories
```

---

## Data Persistence Explained

### How persistence works

Both volumes map container paths to host directories:

```
Container /var/lib/mysql    ←──► Host /home/lwin/data/mariadb
Container /var/www/html     ←──► Host /home/lwin/data/wordpress
```

Data written by containers is actually written to the host. When containers are destroyed and recreated, they remount the same host directories and find their data intact.

### First-run detection

**MariaDB** ([entrypoint.sh](srcs/requirements/mariadb/tools/entrypoint.sh)):
```bash
if [ ! -d "/var/lib/mysql/mysql" ]; then
    # only runs when host directory is empty (truly first time)
    mysql_install_db ...
    exec mysqld --init-file=/tmp/init.sql   # creates DB, users, passwords
fi
exec mysqld   # all subsequent starts go here directly
```

**WordPress** ([setup.sh](srcs/requirements/wordpress/tools/setup.sh)):
```bash
if [ ! -f /var/www/html/wp-config.php ]; then
    # only runs when wp-config.php doesn't exist yet
    wp core download
    wp config create ...
    wp core install ...
fi
exec php-fpm8.2 -F   # always runs
```

### Persistence after VM reboot

After rebooting the VM:
1. Host directories `/home/lwin/data/mariadb` and `/home/lwin/data/wordpress` still exist
2. Run `make up`
3. Both containers mount the existing data — MariaDB skips init, WordPress skips install
4. All data, posts, users, and settings are intact

---

## Changing Port Configuration

All internal ports are controlled from `srcs/.env`. No other file needs to be edited.

### Change PHP-FPM port (WordPress ↔ NGINX)
```bash
# srcs/.env
WP_PORT=9001   # was 9000
```
Then rebuild:
```bash
make up
```
This automatically updates both the WordPress php-fpm listener and the NGINX `fastcgi_pass` directive via Docker build args.

### Change MariaDB port
```bash
# srcs/.env
MARIADB_PORT=3307   # was 3306
```
Then rebuild:
```bash
make up
```
This updates both the MariaDB `--port` flag and the WordPress `--dbhost=mariadb:PORT` connection string.

### NGINX port (443)
Do not change. The subject requires port 443 as the only public entry point.

---

## Security Notes

- Secrets files are mounted read-only into containers at `/run/secrets/<name>`
- They are never part of the Docker image layers — `docker history` will not show them
- The `.env` file and `secrets/` directory are both in `.gitignore`
- No password appears in any Dockerfile
- MariaDB is not exposed to the host network — only reachable by containers on `inception_network`
- WordPress PHP-FPM is not exposed to the host network — only reachable by NGINX
