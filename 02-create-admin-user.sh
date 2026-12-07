#!/usr/bin/env bash
# =============================================================================
# 02-create-admin-user.sh
# Create a root admin user, then turn on authentication in /etc/mongod.conf.
# Usage: sudo ./02-create-admin-user.sh
#   Asks for the username and password (the password is not echoed and is not
#   passed on the command line).
# =============================================================================
set -Eeuo pipefail
trap 'echo "ERROR (exit $?) at line $LINENO: $BASH_COMMAND" >&2' ERR

CONF="/etc/mongod.conf"

[[ $EUID -eq 0 ]] || { echo "Run as root: sudo $0"; exit 1; }
command -v mongosh >/dev/null 2>&1 || { echo "mongosh not found. Run 01-install-mongodb.sh first."; exit 1; }
systemctl is-active --quiet mongod || { echo "mongod is not running: sudo systemctl start mongod"; exit 1; }

if grep -Eq '^\s*authorization:\s*enabled' "$CONF"; then
  echo "Authentication is already enabled in $CONF. Nothing to do."
  exit 0
fi
if grep -Eq '^security:' "$CONF"; then
  echo "$CONF already has a 'security:' section. Add 'authorization: enabled' under it by hand."
  exit 1
fi

read -rp "Admin username: " MONGO_ADMIN_USER
[[ "$MONGO_ADMIN_USER" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "Use letters, digits, '.', '_' or '-' only."; exit 1; }
read -rsp "Admin password: " MONGO_ADMIN_PWD; echo
read -rsp "Repeat password: " PWD2; echo
[[ "$MONGO_ADMIN_PWD" == "$PWD2" ]] || { echo "Passwords do not match."; exit 1; }
(( ${#MONGO_ADMIN_PWD} >= 12 )) || { echo "Use at least 12 characters."; exit 1; }
export MONGO_ADMIN_USER MONGO_ADMIN_PWD

echo "==> Creating user '$MONGO_ADMIN_USER' with role root on admin"
# mongosh reads the values from the environment, so they never appear in 'ps'
mongosh --quiet admin --eval '
  db.createUser({
    user: process.env.MONGO_ADMIN_USER,
    pwd:  process.env.MONGO_ADMIN_PWD,
    roles: [ { role: "root", db: "admin" } ]
  })'
unset MONGO_ADMIN_PWD PWD2

echo "==> Enabling authentication in $CONF"
cp -a "$CONF" "$CONF.bak.$(date +%Y%m%d%H%M%S)"
printf '\nsecurity:\n  authorization: enabled\n' >> "$CONF"
systemctl restart mongod
sleep 2
systemctl is-active --quiet mongod || { echo "mongod did not restart. Check: journalctl -u mongod -n 50"; exit 1; }

echo
echo "Done. Connect with:"
echo "  mongosh -u $MONGO_ADMIN_USER -p --authenticationDatabase admin"
