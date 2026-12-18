# Installation guide

## Prerequisites

- Linux with Bash (Ubuntu recommended in the course), Git, and working Docker.
- Windows: Docker Desktop with WSL2 Ubuntu integration; open an Ubuntu terminal, not PowerShell.
- Internet access to Docker Hub and system repositories when building.
- Optional native build: g++, make, pkg-config, libpqxx-dev, ShellCheck.

Install Docker using the official instructions for your OS:
https://docs.docker.com/engine/install/ubuntu/ or https://docs.docker.com/desktop/setup/install/windows-install/

Check your environment:

```bash
docker version
docker info
git --version
```

On Windows, extract the ZIP in your WSL Linux home folder when possible, e.g. ~/sis-project.
Use LF line endings in Bash scripts. Git users can set `git config core.autocrlf input`.

## Installation

```bash
cd sis-project
chmod +x sis scripts/*.sh tests/*.sh
cp .env.example .env
chmod 600 .env
nano .env
./scripts/start.sh
./scripts/status.sh
./sis --help
```

The start script creates the named volume and internal bridge, starts the official
`postgres:latest` image, and polls PostgreSQL with `pg_isready` up to 60 times at
two-second intervals. It then builds the multi-stage C++ image, starts the application
container and initializes the students table. If startup fails, the script removes
the containers and network it created during that attempt and retains the volume.

## Configuration

Write one literal `KEY=value` per line. Do not add shell quotes. The parser preserves
characters such as `$`, `#` and `=` inside a value and rejects duplicate or unknown keys.
Choose a separate app image name without whitespace. The scripts reject `postgres`,
`postgres:latest` and equivalent Docker Hub names to protect the database image.
Do not commit .env. The initial example password is only for a local fictional-data demo.

| Variable | Default/example | Purpose |
|---|---|---|
| SIS_PROJECT | sis-project | Docker resource name prefix; use a unique prefix for a separate instance |
| SIS_IMAGE | sis-project-app:local | Local image tag |
| POSTGRES_DB | sis | Database name |
| POSTGRES_USER | sis_user | PostgreSQL user |
| POSTGRES_PASSWORD | local-demo-only-change-me | Local database password with at least 8 characters, including a non-whitespace character |
| DOCKERHUB_USERNAME | omarbadubais2 | School Docker Hub account |

The database host and port are set by start.sh inside the application container.
To use a different config file, set `SIS_ENV_FILE=/absolute/path/to/config.env` consistently
for all commands. Do not change database user/password/name on an existing initialized volume
without making equivalent PostgreSQL changes. To change the image/project prefix, explicitly
stop the old project before editing .env.

PostgreSQL 18+ official images use a version-specific PGDATA under /var/lib/postgresql;
the named volume is mounted at that parent. Major PostgreSQL upgrades can require migration.
Back up real data before upgrading. This assignment uses postgres:latest as required.

## Native development (optional)

These native build commands were tested on Ubuntu 24.04 with libpqxx 7.8.1.
The Ubuntu 26.04 runner with libpqxx 7.10 aborted on exit from `./build/sis --help`,
matching a [reported libpqxx issue](https://github.com/jtv/libpqxx/issues/1195).
Use Ubuntu 24.04 for the native build or run the standard Docker setup, which supplies
its own compiler and libraries.

```bash
sudo apt-get update
sudo apt-get install -y g++ make pkg-config libpqxx-dev shellcheck
make unit
make all
make native
make scripts-check
./build/sis --help
```

`make native` runs the linked executable with a temporary log and no database credentials.
It checks help, invalid input, configuration errors and logging failures without starting Docker.

The normal CLI is `./sis`, which executes the program inside the container. Native database
commands require DB_HOST, DB_PORT, POSTGRES_DB, POSTGRES_USER, POSTGRES_PASSWORD and a reachable
database; the standard container design deliberately does not expose a host DB port.

## Docker Hub publication

1. Create/log in to the required school-email account.
2. Create a public repository named sis-project-app.
3. Set DOCKERHUB_USERNAME in .env.
4. Run `docker login` and authenticate yourself.
5. Run `./scripts/start.sh`, then `./scripts/push.sh v1.0`.
6. Confirm both tags in Docker Hub and update README with the true public URL.

## Troubleshooting

- **Docker unavailable**: start Docker Desktop/Engine and check permission with docker info.
- **Database not ready**: use `docker logs sis-project-db` and inspect disk space/config.
- **Authentication failed after modifying .env**: an existing volume retains the original
  database credentials. Restore the previous settings or migrate credentials properly.
- **Permission denied running scripts**: run chmod +x as shown above; check LF line endings.
- **Name collision**. Run `./scripts/status.sh` to locate a container, bridge or volume
  whose `org.sis.project` label differs from `SIS_PROJECT`. Restore the original configuration
  to access its records. For an independent instance choose a fresh project prefix and app tag.
- **Schema/database errors**: review app stderr and `docker exec sis-project-app cat /tmp/sis.log`.
- **Need a clean demo database**: run reset only after confirming data can be discarded.

See [MANUAL.md](MANUAL.md) for commands and exit codes.
