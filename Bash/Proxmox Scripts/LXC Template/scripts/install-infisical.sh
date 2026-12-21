#!/bin/bash
# =============================================================================
#  install-infisical.sh - PROVISION_SCRIPTS hook for create-lxc.sh
#
#  Run install-docker.sh first. This stages a self-hosted Infisical stack
#  (backend, Postgres, Redis; image versions pinned) in /opt/infisical and
#  installs /usr/local/sbin/infisical-init. It starts nothing and creates NO
#  secrets: a template must not hold ENCRYPTION_KEY, AUTH_SECRET or the
#  database password, or every clone would share them.
#
#  On each clone, run once:
#      infisical-init https://infisical.example.com
#  It writes /opt/infisical/.env (mode 600) with fresh secrets, starts the
#  stack and prints the next steps. It refuses to run again if .env exists.
#
#  LOSING ENCRYPTION_KEY LOSES EVERY SECRET. Copy .env to an encrypted store
#  (SOPS + age, and the password manager) before putting anything in Infisical.
#
#  To upgrade: change the image tags in docker-compose.yml, then
#      docker compose -f /opt/infisical/docker-compose.yml pull && \
#      docker compose -f /opt/infisical/docker-compose.yml up -d
#  Postgres major upgrades need a dump and restore: do not bump 17 casually.
# =============================================================================
set -Eeuo pipefail

command -v docker >/dev/null || { echo "install-infisical.sh: run install-docker.sh first" >&2; exit 1; }

install -d -m 0750 /opt/infisical

cat > /opt/infisical/docker-compose.yml <<'EOF'
# Pinned image tags. Settings and secrets come from .env (see infisical-init).
services:
  backend:
    container_name: infisical-backend
    image: infisical/infisical:v0.167.29
    restart: unless-stopped
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_started
    env_file: .env
    environment:
      NODE_ENV: production
    ports:
      # Plain HTTP on the LAN: put a TLS reverse proxy in front of it.
      - "8080:8080"
    networks: [infisical]

  redis:
    container_name: infisical-redis
    image: redis:7.4.12-alpine
    restart: unless-stopped
    volumes:
      - redis_data:/data
    networks: [infisical]

  db:
    container_name: infisical-db
    image: postgres:17.12-alpine
    restart: unless-stopped
    env_file: .env
    volumes:
      - pg_data:/var/lib/postgresql/data
    networks: [infisical]
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U $${POSTGRES_USER} -d $${POSTGRES_DB}"]
      interval: 5s
      timeout: 10s
      retries: 10

volumes:
  pg_data:
  redis_data:

networks:
  infisical:
EOF
chmod 0640 /opt/infisical/docker-compose.yml

cat > /usr/local/sbin/infisical-init <<'EOF'
#!/bin/bash
# First start of Infisical on this container. See install-infisical.sh.
set -Eeuo pipefail
dir=/opt/infisical
site_url="${1:-}"
[[ $EUID -eq 0 ]] || { echo "Run as root." >&2; exit 1; }
[[ "$site_url" =~ ^https?://[^[:space:]]+$ ]] \
    || { echo "Usage: infisical-init <site-url>   e.g. https://infisical.example.com" >&2; exit 1; }
[[ ! -e "$dir/.env" ]] || { echo "$dir/.env exists: this container is already initialised." >&2; exit 1; }

umask 077
db_pass="$(openssl rand -hex 24)"
cat > "$dir/.env" <<ENV
ENCRYPTION_KEY=$(openssl rand -hex 16)
AUTH_SECRET=$(openssl rand -base64 32)
POSTGRES_USER=infisical
POSTGRES_PASSWORD=${db_pass}
POSTGRES_DB=infisical
DB_CONNECTION_URI=postgres://infisical:${db_pass}@db:5432/infisical
REDIS_URL=redis://redis:6379
SITE_URL=${site_url%/}
# Mail (needed for invites and password recovery). Fill in, then:
#   docker compose -f $dir/docker-compose.yml up -d
# SMTP_HOST=
# SMTP_PORT=587
# SMTP_FROM_ADDRESS=
# SMTP_FROM_NAME=Infisical
# SMTP_USERNAME=
# SMTP_PASSWORD=
ENV
chmod 0600 "$dir/.env"

docker compose -f "$dir/docker-compose.yml" up -d
cat <<MSG

Infisical is starting on port 8080 (SITE_URL ${site_url%/}).

Do these now, before storing any secret in it:
  1. Copy $dir/.env to an encrypted store outside this container
     (SOPS + age, and the password manager). Losing ENCRYPTION_KEY
     loses every secret.
  2. Open the site, create the admin account, turn on MFA, then turn off
     open sign-up (Admin > Authentication).
  3. Put a TLS reverse proxy in front of port 8080. Do not expose it publicly.
MSG
EOF
chmod 0750 /usr/local/sbin/infisical-init

# Pull the images now so a clone starts quickly (images hold no secrets).
docker compose -f /opt/infisical/docker-compose.yml pull
echo "Infisical staged in /opt/infisical. Run 'infisical-init <site-url>' on the clone."
