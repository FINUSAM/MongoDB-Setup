# MongoDB Setup

Install MongoDB Community Edition 8.0 on Ubuntu and turn on authentication with a root admin user.

| Script | Runs on | What it does |
| --- | --- | --- |
| `01-install-mongodb.sh` | The Ubuntu server | Adds MongoDB's apt repo for your Ubuntu release, installs `mongodb-org` and starts `mongod` |
| `02-create-admin-user.sh` | The Ubuntu server | Asks for a username and password, creates a `root` user on `admin`, then enables `authorization` in `/etc/mongod.conf` and restarts |

## Before you start

- Ubuntu **22.04 (jammy)** or **24.04 (noble)**, amd64 or arm64, with internet access. The script detects the release itself.
- On x86_64, a CPU with **AVX**. MongoDB 5.0 and later won't start without it. Some older or virtual CPUs don't expose it, and script 01 checks this.
- To use another MongoDB series, change `MONGO_SERIES` at the top of script 01. Check releases here: https://www.mongodb.com/try/download/community-edition/releases

## Install

```bash
git clone <this-repo-url>
cd MongoDB-Setup
chmod +x *.sh
sudo ./01-install-mongodb.sh
sudo ./02-create-admin-user.sh
```

Script 02 doesn't echo the password or put it on the command line. It backs up `/etc/mongod.conf` before changing it.

## Verify

```bash
mongod --version                     # db version v8.0.x
systemctl status mongod
mongosh -u <username> -p --authenticationDatabase admin --eval 'db.runCommand({ connectionStatus: 1 })'
mongosh --eval 'db.adminCommand({ listDatabases: 1 })'   # without login: must fail with "requires authentication"
```

## Allow remote connections (optional)

MongoDB listens on `127.0.0.1` only. To reach it from other servers:

1. In `/etc/mongod.conf`, set `net.bindIp: 127.0.0.1,<server-private-ip>`.
2. Allow port 27017 only from your app servers: `sudo ufw allow from <app-server-ip> to any port 27017`.
3. `sudo systemctl restart mongod`.

Never expose 27017 to the internet.

## Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| `mongod` exits with `Illegal instruction` (status 4/ILL) | CPU has no AVX | Use a VM type or CPU with AVX |
| Script 02: "already has a 'security:' section" | `mongod.conf` was edited before | Add `authorization: enabled` under `security:` by hand and restart |
| `Authentication failed` | Wrong user, password or auth database | Add `--authenticationDatabase admin` |
| `mongod` fails after editing the config | YAML indentation error | `journalctl -u mongod -n 50`; restore the `.bak` file |

## Notes

- Upstream docs: https://www.mongodb.com/docs/manual/tutorial/install-mongodb-on-ubuntu/
