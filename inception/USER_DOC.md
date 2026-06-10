# User Documentation — Inception

## What Services Are Provided

This stack runs three services together:

| Service | What it does | How you reach it |
|---------|-------------|-----------------|
| **NGINX** | Handles all incoming HTTPS traffic, serves WordPress pages | `https://lwin.42.fr` (port 443) |
| **WordPress** | The website and admin panel | Via NGINX — no direct access |
| **MariaDB** | Stores all WordPress content, users, settings | Internal only — no direct access |

NGINX is the only door into the system. WordPress and MariaDB are not reachable from outside — they only talk to each other inside the private Docker network.

---

## Starting the Project

### First time (or after `make fclean`)
```bash
make build
```
This creates the data directories on the host, builds all Docker images, and starts all containers.

### After a reboot or `make down`
```bash
make up
```
Rebuilds images if needed and starts all containers. Existing data is preserved.

---

## Stopping the Project

| Command | Effect |
|---------|--------|
| `make down` | Stops and removes containers. Data on disk is kept. |
| `make clean` | Stops containers and removes Docker volumes. Data on disk is kept. |
| `make fclean` | Removes everything including host data at `/home/lwin/data/`. **Data is lost.** |

---

## Accessing the Website

1. Make sure `lwin.42.fr` resolves to your VM. Check `/etc/hosts` contains:
   ```
   127.0.0.1  lwin.42.fr
   ```

2. Open a browser and go to:
   ```
   https://lwin.42.fr
   ```

3. A **self-signed certificate warning** will appear. This is expected. Click "Advanced" → "Accept the risk and continue" (Firefox) or "Proceed anyway" (Chrome).

4. The WordPress site will load.

**HTTP does not work** — `http://lwin.42.fr` will be refused. Only HTTPS on port 443 is accepted.

---

## Accessing the Administration Panel

1. Go to:
   ```
   https://lwin.42.fr/wp-admin
   ```

2. Log in with the administrator account:
   - **Username**: `nmaster`
   - **Password**: contents of `secrets/wp_admin_pw.txt`

3. From the dashboard you can edit pages, manage users, install plugins, and configure the site.

---

## Available Accounts

### WordPress Administrator
- Username: `nmaster`
- Password: stored in `secrets/wp_admin_pw.txt`
- Role: Full admin access

### WordPress Regular User
- Username: `wpeditor`
- Password: stored in `secrets/wp_user_pw.txt`
- Role: Author (can write posts, add comments)

### Database Access (for troubleshooting)
To log into the MariaDB database directly:
```bash
docker exec -it mariadb mariadb -u wpuser -p wordpress
# enter password from secrets/db_password.txt
```

To log in as root:
```bash
docker exec -it mariadb mariadb -u root -p
# enter password from secrets/db_root_password.txt
```

---

## Locating and Managing Credentials

All credentials are stored in the `secrets/` directory at the repository root. These files are **never committed to git**.

| File | Contains |
|------|----------|
| `secrets/db_root_password.txt` | MariaDB root password |
| `secrets/db_password.txt` | MariaDB password for the WordPress user (`wpuser`) |
| `secrets/wp_admin_pw.txt` | WordPress administrator password (`nmaster`) |
| `secrets/wp_user_pw.txt` | WordPress regular user password (`wpeditor`) |
| `secrets/wp_db_password.txt` | Password WordPress uses to connect to the database |

To change a password:
1. Edit the relevant file in `secrets/`
2. Run `make fclean` to wipe the database
3. Run `make build` to recreate everything with the new password

---

## Checking That Services Are Running

### Quick status check
```bash
docker compose -f srcs/docker-compose.yml ps
```
All three containers (`mariadb`, `wordpress`, `nginx`) should show status `running`.

### Check logs for a specific service
```bash
docker compose -f srcs/docker-compose.yml logs mariadb
docker compose -f srcs/docker-compose.yml logs wordpress
docker compose -f srcs/docker-compose.yml logs nginx
```

### Verify the website is responding
```bash
curl -k https://lwin.42.fr
```
Should return HTML. The `-k` flag skips certificate validation for the self-signed cert.

### Verify TLS version
```bash
openssl s_client -connect lwin.42.fr:443 -tls1_2
```
Should connect successfully. TLS 1.0 and 1.1 are rejected.

### Verify volumes exist and contain data
```bash
docker volume ls
docker volume inspect inception-main_DB
docker volume inspect inception-main_WordPress
ls /home/lwin/data/mariadb
ls /home/lwin/data/wordpress
```
