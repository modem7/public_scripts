#!/bin/bash
# =============================================================================
#  install-docker.sh - PROVISION_SCRIPTS hook for create-lxc.sh
#
#  Installs Docker Engine and the compose plugin from Docker's own apt
#  repository (Ubuntu or Debian). Runs as root inside the container.
#
#  The container needs nesting, and, if it is unprivileged, keyctl:
#      NESTING="1"   KEYCTL="1"
#  Also add this to UU_EXTRA_ORIGINS so unattended-upgrades updates Docker:
#      'origin=Docker,archive=${distro_codename}'
# =============================================================================
set -Eeuo pipefail
export DEBIAN_FRONTEND=noninteractive

# shellcheck source=/dev/null
. /etc/os-release
case "$ID" in
    ubuntu|debian) ;;
    *) echo "install-docker.sh: unsupported OS '$ID'" >&2; exit 1 ;;
esac

apt-get install -y --no-install-recommends ca-certificates curl gnupg

install -m 0755 -d /etc/apt/keyrings
curl -fsSL --retry 3 "https://download.docker.com/linux/${ID}/gpg" -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

arch="$(dpkg --print-architecture)"
printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/%s %s stable\n' \
    "$arch" "$ID" "${UBUNTU_CODENAME:-$VERSION_CODENAME}" > /etc/apt/sources.list.d/docker.list

apt-get update
apt-get install -y --no-install-recommends \
    docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

systemctl enable --now docker

# Let the admin user (if there is one) run docker without sudo.
for u in $(getent group sudo | cut -d: -f4 | tr ',' ' '); do
    usermod -aG docker "$u"
done

docker --version
docker compose version
