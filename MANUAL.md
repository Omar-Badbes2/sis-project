# User manual

## Lifecycle

Each of the five scripts accepts `--help` without a configuration file or a running
Docker daemon. An unrecognized argument returns exit code 1 before any resource changes.
For example, `./scripts/stop.sh --help` prints usage and leaves the database running.

```bash
./scripts/start.sh      # create or reuse the network and data volume; run both containers
./scripts/status.sh     # show both containers, network and volume
./scripts/stop.sh       # remove containers and bridge; preserve student data
./scripts/reset.sh      # interactive confirmation, then delete all student data
./scripts/reset.sh --yes  # deliberate noninteractive destructive reset
./scripts/push.sh v1.0 # publish image after docker login
```

Repeated start rebuilds the app and recreates its stateless container but retains the database.
Stop asks PostgreSQL to shut down before removing the database container. It keeps the volume.
Reset requires confirmation and deletes the named volume. The built image remains available.

### Reading status

`./scripts/status.sh` reports each container's state and checks whether a running
database accepts TCP connections. Wait for `PostgreSQL: ready` before a demo.
An `exited` container can be recovered with `./scripts/start.sh`. After a normal
stop, both containers and the network should be absent and the volume should be present.

If status reports a name collision, check `SIS_ENV_FILE` and `SIS_PROJECT`.
Start, stop and reset check existing ownership labels before changing resources.
Use a separate project prefix for a separate database.

## Student operations

```bash
./sis add --id 1001 --name Ali --surname Yilmaz --dept CSE --email ali@school.edu
./sis list
./sis update --id 1001 --email ali.yilmaz@school.edu
./sis update --id 1001 --dept "Computer Engineering" --name Ali
./sis delete --id 1001
./sis --help
```

Add requires all five fields. Update requires the ID and at least one editable field.
The ID is immutable. Delete requires only the ID. List shows a tab-separated header and
records sorted by ID; an empty database shows only the header.

### Updating several fields together

The following example assumes student 7 already exists and the new address is unused.

```bash
./sis update --id 7 --name Deniz --surname Aydin --dept "Applied Science" --email new@school.edu
./sis list
```

The row for 7 appears before 1001 even when 1001 was added first. If a different
student already uses the requested email address, the update returns 3 and all
four fields keep their previous values. Correct the email and retry the entire
update. Other students' records are unaffected.

## Validation and errors

- ID: decimal integer 1 through 2147483647; unique.
- Name, surname and department must each contain valid UTF-8 text of at most 100 bytes.
  The CLI rejects control characters and fields containing only whitespace, including Unicode spaces.
- Email: conventional ASCII address, maximum 254 bytes; unique (case-sensitive).
  This is not a full RFC email validator and does not verify mailbox existence.
- Missing/malformed options and duplicate options are rejected.
- Values containing SQL punctuation remain literal data because queries use parameters.

| Exit code | Meaning |
|---|---|
| 0 | Command completed |
| 2 | Invalid input or CLI usage |
| 3 | Duplicate value or missing record |
| 4 | PostgreSQL connection or SQL failure |
| 5 | Other application/configuration failure |
| 1 (script) | Docker/orchestration/configuration failure |

### Using the CLI in a shell

Check the exit status before interpreting output. For example, a failed database
query and a successful query with no student records have different meanings.

```bash
if rows=$(./sis list); then
  printf '%s\n' "$rows"
else
  code=$?
  printf 'List failed with exit code %s\n' "$code" >&2
fi
```

An empty table still prints the header. When the query fails, the program leaves
stdout empty. A native build can run `./build/sis --help` without a database.
The `./sis` wrapper needs the app container even for help.

The CLI prints output on stdout and logs/errors on stderr. Inspect the current app container log:

```bash
docker exec sis-project-app cat /tmp/sis.log
```

The file is temporary inside the application container. It is cleared when the app container
is recreated. Logs omit the DB password and student personal details. For production,
use proper secrets management, authentication, and protected centralized logging.
