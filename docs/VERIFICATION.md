# Local verification

Tests ran on 2026-12-18 in the Ubuntu 24.04 workspace.

| Check | Result |
|---|---|
| Native C++17 build | Passed. The CLI linked against libpqxx and libpq, and `./build/sis --help` exited successfully. |
| [Unit tests](UNIT_TEST_RESULTS.txt) | 34/34 passed on the host, including ID, email, UTF-8 and command boundaries. |
| Native CLI | All four checks passed without a database, including the stdout and stderr contract and failure to write the log. |
| [Docker integration checks](INTEGRATION_TEST_RESULTS.txt) | 25/25 passed against PostgreSQL 19.0. The suite checked the complete TSV output, repeated startup, ownership collisions and recovery. |
| Docker configuration | The multi-stage build succeeded. The app ran as `sis` on an internal bridge with no published PostgreSQL port. |
| [Public Docker Hub image](https://hub.docker.com/r/omarbadubais2/sis-project-app) | Anonymous pulls of `v1.0` and `latest` succeeded. The published CLI displayed help successfully. |
| Bash | All twelve shell files passed syntax checks and ShellCheck. The required script inventory passed and no Compose manifest was present. |
| Configuration | Ten parser checks and five script argument checks passed without contacting Docker. |
| Workflow file | PyYAML parsed `.github/workflows/ci.yml` locally. [GitHub Actions](https://github.com/Omar-Badbes2/sis-project/actions/workflows/ci.yml) records hosted runs for each revision. |

The integration suite used a temporary configuration and a separate named volume.
It tested CRUD, duplicate constraints, UTF-8, transaction rollback, SQL and connection
errors, logging, restart persistence, failed startup cleanup and reset confirmation.
The expected errors printed during these checks include a deliberately incorrect
database password. The script checked the exit codes and confirmed that the original
row survived. No test containers, networks, volumes or tagged test images remained.

## Installed tools

| Environment | Versions verified |
|---|---|
| Host | Bash 5.2.21, Git 2.43.0, g++ 13.3.0, GNU Make 4.3, pkg-config 1.8.1, ShellCheck 0.9.0 |
| Host PostgreSQL libraries | libpqxx 7.8.1, libpq 16.16 |
| Docker | Client and daemon 29.1.3 |
| App image build stage | Debian Bookworm, g++ 12, libpqxx 6.4.5, libpq 15.20 |
| Database image | `postgres:latest` reported PostgreSQL 19.0 during the run. The tag can change. |

Buildx was absent. Docker used its legacy builder and printed a deprecation warning.
The image built successfully. Both tags resolved to the same digest on 18 December 2026.

```text
sha256:c65aee5e71afd6051c19dfa486f3c56b0b930a498a55e1f1e6a8355234f15d1e
```

## Reproduce the checks

Run these commands from the project root with a reachable Docker daemon.

```bash
make check
make integration
```

`make check` includes `shellcheck scripts/*.sh` and a second pass that follows
the sourced files. The workflow runs the same tests and then verifies the
submission archive with `make package` inside the Git checkout.
