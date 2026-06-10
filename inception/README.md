*This project has been created as part of the 42 curriculum by lwin.*

# Inception

## Description

Inception is a system administration project that sets up a small web hosting infrastructure using Docker and Docker Compose. The goal is to deploy three containerised services — NGINX, WordPress with PHP-FPM, and MariaDB — that communicate over a private Docker network, with persistent data stored on the host machine via named volumes.

The entire stack is launched with a single `make build` command. NGINX is the only public entry point, accepting HTTPS connections on port 443 using TLS 1.2 or 1.3. All service configuration is driven by environment variables and Docker secrets — no passwords are stored in the images or the repository.

### Services

| Container | Role | Internal Port |
|-----------|------|--------------|
| nginx | Reverse proxy, SSL termination | 443 (public) |
| wordpress | PHP-FPM application server | 9000 (internal) |
| mariadb | Database server | 3306 (internal) |

---

## Instructions

### Prerequisites

- Docker Engine (20.10+) and Docker Compose v2
- A Linux virtual machine (required by the subject)
- The domain `lwin.42.fr` must resolve to your VM's local IP — add this to `/etc/hosts`:
  ```
  127.0.0.1  lwin.42.fr
  ```

### Setup

1. Clone the repository into an empty directory:
   ```bash
   git clone <repo_url>
   cd inception
   ```

2. Create the secrets files (these are gitignored — you must create them manually):
   ```bash
   mkdir -p secrets
   echo "your_root_password"   > secrets/db_root_password.txt
   echo "your_db_password"     > secrets/db_password.txt
   echo "your_admin_password"  > secrets/wp_admin_pw.txt
   echo "your_user_password"   > secrets/wp_user_pw.txt
   echo "your_db_wp_password"  > secrets/wp_db_password.txt
   ```

3. Build and start the stack:
   ```bash
   make build
   ```

4. Open your browser and visit: `https://lwin.42.fr`
   A self-signed certificate warning will appear — this is expected. Accept it to continue.

### Makefile Commands

| Command | Effect |
|---------|--------|
| `make build` | Create data directories + build images + start containers |
| `make up` | Build images and start containers (data dirs must exist) |
| `make down` | Stop and remove containers |
| `make clean` | Stop containers and remove volumes |
| `make fclean` | Full clean including host data directories |
| `make restart` | Clean then rebuild everything from scratch |

---

## Project Description

### Design Choices

- **Base image**: `debian:bookworm` (Debian 12, penultimate stable as of 2026)
- **Secrets management**: All passwords are stored in plain-text files under `secrets/` (gitignored) and mounted into containers at `/run/secrets/` via Docker secrets — never baked into images
- **Port configuration**: `WP_PORT` and `MARIADB_PORT` are defined in `.env` and passed as build arguments, so a single `.env` change is enough to reconfigure any internal port
- **First-run detection**: MariaDB uses `--init-file` to configure users and database only on the very first start (detected by absence of `/var/lib/mysql/mysql`); subsequent restarts skip setup entirely

### Virtual Machines vs Docker

Virtual Machines run a complete guest operating system on top of a hypervisor. Each VM has its own kernel, consuming gigabytes of disk and hundreds of megabytes of RAM just for the OS layer. Boot times are measured in minutes.

Docker containers share the host kernel. They carry only the application and its libraries, not a full OS. A container starts in seconds and uses a fraction of the resources. The trade-off is that containers provide weaker isolation than VMs — a kernel-level exploit on the host affects all containers. VMs are appropriate when strong isolation or a different OS is required. Containers are appropriate for deploying multiple services efficiently on the same Linux host.

### Secrets vs Environment Variables

Environment variables (`.env` / `env_file`) are convenient for non-sensitive configuration: domain names, usernames, database names, port numbers. They are visible via `docker inspect` and in shell output.

Docker secrets are mounted as files at `/run/secrets/<name>` inside the container. They are not exposed in `docker inspect`, not printed in logs, and not embedded in the image layers. Any credential — password, API key, token — belongs in a secret, not in an environment variable.

In this project: `.env` holds config, `secrets/*.txt` holds passwords.

### Docker Network vs Host Network

With `network: host`, the container shares the host's network stack directly. There is no network isolation — the container can reach and be reached on any port the host listens on. `--link` creates a direct static link between two containers, which is deprecated and inflexible.

A Docker bridge network (`driver: bridge`) creates a private internal network. Containers on it communicate using service names as hostnames (Docker's internal DNS). Ports are only exposed to the outside world when explicitly declared with `ports:`. In this project, only NGINX exposes port 443 — MariaDB and WordPress are unreachable from outside the Docker network.

### Docker Volumes vs Bind Mounts

A bind mount directly maps a host path into a container: `- /host/path:/container/path`. Simple, but tightly couples the container to the host's directory structure.

A named volume is managed by Docker and appears in `docker volume ls`. It can be inspected with `docker volume inspect`, has a stable name independent of host paths, and survives `docker compose down` without the `-v` flag.

This project uses named volumes configured with `driver_opts` to store data at a known host path (`/home/lwin/data/`), satisfying both the named-volume requirement and the host-path requirement from the subject.

---

## Resources

### Documentation
- [Docker official documentation](https://docs.docker.com/)
- [Docker Compose reference](https://docs.docker.com/compose/compose-file/)
- [NGINX documentation](https://nginx.org/en/docs/)
- [WordPress WP-CLI handbook](https://developer.wordpress.org/cli/commands/)
- [MariaDB server documentation](https://mariadb.com/kb/en/documentation/)
- [PHP-FPM configuration](https://www.php.net/manual/en/install.fpm.configuration.php)
- [Docker secrets](https://docs.docker.com/engine/swarm/secrets/)
- [PID 1 in Docker containers](https://cloud.google.com/architecture/best-practices-for-building-containers)

### AI Usage

Claude (Anthropic) was used during this project for the following purposes:

- **Conceptual explanations**: Understanding Docker networking, volume persistence, TLS configuration, and PID 1 behaviour in containers
- **Code review**: Checking Dockerfiles and entrypoint scripts against the evaluation rules (no background processes, no infinite loops, no passwords in images)
- **Documentation**: Help structure documentation

All design decisions, code were validated manually.