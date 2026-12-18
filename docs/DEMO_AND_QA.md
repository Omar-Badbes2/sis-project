# Live demonstration and Q&A

Presenter: Omar Badubais, 00210304114

## Opening (20 seconds)

Hello, today I will present the Student Information System for System Programming.
It is a C++ command-line application that stores records in PostgreSQL. The system
uses two Docker containers, an internal Docker network and a named data volume.
I will explain the architecture, demonstrate CRUD and show how testing and CI work.

## Pre-demo checklist

1. Start Docker and confirm docker info works. Ensure the image builds and run the tests.
2. Confirm .env is configured. Use only fictional data.
3. Confirm the latest CI run is green and the public Docker Hub image is accessible if published.
4. Open the repository, Docker Hub page and presentation before the demo.
5. Understand all source files, test cases and error paths.

## Demo script (about 4–6 minutes)

Run from the project root. If the existing volume contains valuable data, do not reset it.
Choose unused IDs or use a separate SIS_PROJECT prefix and config file.

After the second start, point out the two running containers, `PostgreSQL: ready`,
and the named volume. If a resource shows a name collision, check the selected
configuration before continuing. After stopping, show that only the volume remains.

```bash
./scripts/start.sh
./scripts/start.sh
./scripts/status.sh
./sis add --id 1001 --name Ali --surname Yilmaz --dept CSE --email ali@school.edu
./sis list
./sis update --id 1001 --email ali.yilmaz@school.edu
./sis list
./sis add --id 1001 --name Ali --surname Yilmaz --dept CSE --email duplicate@school.edu
./sis update --id 1001 --email invalid-email
./sis list
docker exec sis-project-app cat /tmp/sis.log
./scripts/stop.sh
./scripts/status.sh
./scripts/start.sh
./sis list
./sis delete --id 1001
./sis list
make unit
./scripts/stop.sh
```

Explain: repeated start is safe; duplicate and invalid input fail; student data survives
stop/start because PostgreSQL stores its files in a named volume. The duplicate step
returns exit code 3 and the invalid email returns 2. These failures are intentional.
Optional: demonstrate reset on a disposable demo volume only using ./scripts/reset.sh --yes.

### Demonstrate an atomic update

Run this exercise on a disposable database after the first add, while 1001 still
has its original address. Check that ID 7 and `tan@school.edu` are unused.

```bash
./sis add --id 7 --name Kim --surname Tan --dept Art --email tan@school.edu
./sis list
./sis update --id 7 --name Deniz --email ali@school.edu
echo "$?"
./sis list
./sis delete --id 7
```

The first list shows numeric ordering. The conflicting email triggers exit 3.
Compare both lists and point out that Kim's name and address both stayed unchanged.
This checks rollback after SQL execution. The invalid-email example in the main
demo exercises the earlier input validation step.

## Expected instructor questions

| Question | Suggested answer |
|---|---|
| What is CRUD? | Create/add, read/list, update, delete; basic operations on persistent records. |
| Why use two containers? | The database and application have independent environments and lifecycles. The app can be rebuilt while data stays in PostgreSQL. |
| What is a Docker image vs container? | An image is a packaged filesystem and execution configuration. A container is a running or stopped instance of an image. |
| What is a Docker bridge network? | A private virtual network allows the containers to resolve names and communicate. The DB does not expose a host port. |
| Why use a named volume? | It persists PostgreSQL files beyond the lifetime of a container. |
| Why mount /var/lib/postgresql? | The official 18+ image uses version-specific PGDATA under that directory. Mounting the parent preserves this layout. |
| Why no Docker Compose? | The assignment requires direct Docker commands orchestrated by Bash scripts. |
| What does pg_isready do? | It checks whether PostgreSQL accepts connections. Start waits before schema initialization. |
| What makes start idempotent? | Inspect named resources, reuse owned existing DB/network/volume, recreate the stateless app safely, use CREATE TABLE IF NOT EXISTS. |
| Why use set -Eeuo pipefail? | Failed commands, undefined variables and failing stages of a pipeline become visible; ERR trap reports failures and cleanup handles startup errors. |
| Why use libpqxx? | It provides PostgreSQL connection, result and transaction abstractions for C++. |
| What is a database transaction? | A group of statements with all-or-nothing behavior. commit applies changes; abort or destruction on error rolls back uncommitted work. |
| How do you avoid SQL injection? | Values are sent with exec_params, separate from SQL syntax. |
| How are duplicates handled? | A primary key prevents duplicate IDs and a unique constraint protects email. The application catches unique violations and returns exit 3. |
| How are optional update fields handled? | Each optional field has a Boolean guard in the UPDATE statement; missing fields retain their original value. |
| What happens when the database is stopped? | Connection errors return code 4 and print a useful message without revealing credentials. |
| Unit vs integration tests? | Unit tests exercise parsing and validation without Docker; integration tests exercise the real CLI, containers, SQL, rollback and persistence. |
| What is CI? | A workflow automatically compiles and runs tests and ShellCheck whenever a relevant GitHub change occurs. |
| How do you publish an image? | Authenticate using docker login, tag the image with account/repo and versions, then docker push. |
| What happens if reset runs? | Both containers, network and named volume are removed, destroying student data; confirmation protects against accidental deletion. |
| What are the limitations? | Demonstration-only authentication/configuration, no production secrets manager, logs in the app container are temporary, and a major DB version upgrade requires migration. |

## Closing

The project illustrates how a command-line application can use a separate database service,
how shared infrastructure can be managed by Bash, and why automated tests and transaction
handling matter. I am ready to demonstrate the code and answer questions.

If an unverified requirement remains, state it honestly rather than claiming a successful run.
