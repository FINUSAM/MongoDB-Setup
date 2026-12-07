#!/usr/bin/env bash
# =============================================================================
# 01-install-mongodb.sh
# Install MongoDB Community Edition on Ubuntu from MongoDB's apt repository.
# Usage: sudo ./01-install-mongodb.sh
# =============================================================================
set -Eeuo pipefail
trap 'echo "ERROR (exit $?) at line $LINENO: $BASH_COMMAND" >&2' ERR

MONGO_SERIES="8.0"   # MongoDB release series (repo + signing key)

[[ $EUID -eq 0 ]] || { echo "Run as root: sudo $0"; exit 1; }

# shellcheck disable=SC1091
. /etc/os-release
[[ "${ID:-}" == "ubuntu" ]] || { echo "This script is for Ubuntu (found: ${ID:-unknown})."; exit 1; }
CODENAME="${UBUNTU_CODENAME:-$VERSION_CODENAME}"
case "$CODENAME" in
  jammy|noble) ;;
  *) echo "MongoDB $MONGO_SERIES packages are published for Ubuntu 22.04 (jammy) and 24.04 (noble). Found: $CODENAME"; exit 1 ;;
esac

# MongoDB 5.0+ needs a CPU with AVX on x86_64
if [[ "$(uname -m)" == "x86_64" ]] && ! grep -qw avx /proc/cpuinfo; then
  echo "This CPU has no AVX support. MongoDB $MONGO_SERIES will not start on it."; exit 1
fi

echo "==> Adding the MongoDB $MONGO_SERIES repository for $CODENAME"
apt-get update -qq
apt-get install -y -qq gnupg curl
curl -fsSL "https://www.mongodb.org/static/pgp/server-${MONGO_SERIES}.asc" \
  | gpg --dearmor --yes -o "/usr/share/keyrings/mongodb-server-${MONGO_SERIES}.gpg"
echo "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/mongodb-server-${MONGO_SERIES}.gpg] https://repo.mongodb.org/apt/ubuntu ${CODENAME}/mongodb-org/${MONGO_SERIES} multiverse" \
  > "/etc/apt/sources.list.d/mongodb-org-${MONGO_SERIES}.list"

echo "==> Installing mongodb-org"
apt-get update -qq
apt-get install -y mongodb-org

systemctl enable --now mongod

echo
mongod --version | head -n1
echo
echo "MongoDB is running WITHOUT authentication and listening on 127.0.0.1 only."
echo "Next: sudo ./02-create-admin-user.sh"
