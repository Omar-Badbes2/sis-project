# Student Information System (SIS)

**Student:** Omar Badubais (00210304114)

**GitHub username:** Omar-Badbes2

[Private repository](https://github.com/Omar-Badbes2/sis-project) · [GitHub Actions](https://github.com/Omar-Badbes2/sis-project/actions/workflows/ci.yml)

A C++17 command-line Student Information System for the System Programming term project.
The system uses PostgreSQL through libpqxx, Docker containers, a private bridge network,
a named database volume, and Bash orchestration. **Docker Compose is not used.**

## Architecture

```
Host (Ubuntu / WSL2)
  ./sis add/list/update/delete
        |
        | docker exec
        v
+---------------- Private Docker bridge ----------------+
| C++ app container       PostgreSQL official container |
| sis executable  ------> DB: students (TCP 5432)      |
| input validation        transactions, constraints     |
| libpqxx, logs                  |                     |
+-------------------------------|----------------------+
                                v
                      Named volume: sis-project-data
```

The database is not published on a host port. The application connects by container DNS
name over the internal Docker bridge. Data persists when the containers stop or are replaced.
The application container is stateless except for its temporary log; a new application
container starts a new log file.

## Quick start

Install Docker Engine on Ubuntu or Docker Desktop with WSL2 integration on Windows
(see [INSTALL.md](INSTALL.md)). From a Bash terminal:

```bash
chmod +x sis scripts/*.sh tests/*.sh
cp .env.example .env
chmod 600 .env
# Edit .env; use a strong local password for anything beyond sample data.
./scripts/start.sh
./sis --help
./sis add --id 1001 --name Ali --surname Yilmaz --dept CSE --email ali@school.edu
./sis list
./sis update --id 1001 --email ali.yilmaz@school.edu
./sis delete --id 1001
./scripts/status.sh
./scripts/stop.sh
```

Starting directly also creates a demo .env if absent. Use fictional student data.
Run from the repository root. Quote arguments containing spaces.

## Features

- Student ID (positive integer), name, surname, department and email.
- CRUD with parameterized SQL and database constraints.
- Atomic transactions, explicit commit, automatic rollback on exceptions.
- Friendly failure messages and nonzero exit codes.
- Timestamped logs on stderr and in the app container at /tmp/sis.log.
- Idempotent Bash lifecycle scripts, internal Docker network and named volume.
- C++ unit tests and isolated Docker checks for CRUD, rollback, recovery and resource ownership.

## Repository layout

| Path | Purpose |
|---|---|
| src/, include/ | CLI parser, validation, database and logging |
| Makefile | C++17 compilation and tests |
| Dockerfile | Multi-stage application build |
| sis | Host CLI wrapper using docker exec |
| scripts/ | Bash orchestration |
| tests/ | Unit and integration suite |
| tools/package.py | Build and verify a ZIP from the checked-out commit |
| .github/workflows/ci.yml | GitHub Actions |
| .env.example | Local configuration template |
| INSTALL.md, MANUAL.md | Installation and operating instructions |
| docs/ | Demo, Q&A, project workflow and verification |

## Testing

```bash
make check                # native CLI, unit tests, configuration and Bash checks
make integration          # isolated Docker resources and a real PostgreSQL instance
```

For a quick check without Docker or a C++ compiler, run `make scripts-check`.
It verifies the five lifecycle scripts, checks for unexpected Compose files, runs
ShellCheck and exercises the configuration parser and script arguments. For C++
parser tests alone, run `make unit`. The native application requires libpqxx and
pkg-config. See [installation requirements](INSTALL.md).

The GitHub Actions workflow defines a native build, unit tests, ShellCheck and Docker
integration tests on Linux. See the [local verification results](docs/VERIFICATION.md)
for the tested versions and output from both suites.

## Submission archive

From a clean Git checkout, run `make package` with Python 3 installed. It creates
`00210304114 - OMAR - BADUBAIS.zip` in the project root. The command verifies
the file list, file contents and executable flags against the current commit,
including the hidden workflow file. It reports the commit ID and archive checksum.
Local build outputs and untracked secrets stay out of the archive.

After extracting the ZIP, enter `sis-project` and run `make check` followed by
`make integration`. Both commands work without the Git history.

## Docker Hub

[Public Docker Hub repository](https://hub.docker.com/r/omarbadubais2/sis-project-app)

Both `v1.0` and `latest` were verified with anonymous pulls on 18 December 2026.
To try the published CLI without a database, run the following commands.

```bash
docker pull omarbadubais2/sis-project-app:v1.0
docker run --rm --network none omarbadubais2/sis-project-app:v1.0 sis --help
```

For database operations, use the quick start above. It builds the app locally and
connects it to PostgreSQL on the internal network.

## Documentation

- [Installation](INSTALL.md)
- [User manual](MANUAL.md)
- [Presentation slides](docs/SIS_Presentation_Final.pptx)
- [Live demo and Q&A](docs/DEMO_AND_QA.md)
- [GitHub project workflow](docs/GITHUB_WORKFLOW.md)
- [Verification](docs/VERIFICATION.md)

## Sources / references

- Course-provided *System Programming Term Project (Personal)* guidelines.
- Docker official PostgreSQL image usage and PGDATA changes: https://hub.docker.com/_/postgres
- libpqxx documentation: https://libpqxx.readthedocs.io/
- Docker CLI reference: https://docs.docker.com/reference/cli/docker/
- PostgreSQL transaction tutorial: https://www.postgresql.org/docs/current/tutorial-transactions.html
- GitHub Actions documentation: https://docs.github.com/actions
- ShellCheck: https://www.shellcheck.net/

License: MIT. See [LICENSE](LICENSE). Review course AI-use and individual-work rules
before submission and disclose assistance if required.
