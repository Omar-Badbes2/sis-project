# GitHub workflow and submission checklist

Student: Omar Badubais (00210304114)
GitHub: Omar-Badbes2
Docker Hub: omarbadubais2

The [Docker Hub image](https://hub.docker.com/r/omarbadubais2/sis-project-app) is public.
See [verification results](VERIFICATION.md) for image and test details.
GitHub activity and school-email eligibility must be verified separately.

## Repository

[Omar-Badbes2/sis-project](https://github.com/Omar-Badbes2/sis-project) is private.
Reviewers need repository access. The initial implementation is on
`feature/sis-implementation`, with `develop` as the review target and `main` as the default branch.

1. Use feature branches for changes. Open pull requests into `develop` and review each diff.
   The course prohibits direct pushes to `main` and `develop`.
2. Set branch protection rules, if supported, to require pull requests.
3. Track genuine work through issues, milestones, Projects and weekly Wiki notes.
4. Check [GitHub Actions](https://github.com/Omar-Badbes2/sis-project/actions/workflows/ci.yml)
   and record actual results. Never backdate or fabricate progress.

Example workflow after setting up a working repository (adapt branch name and actual files):

```bash
git switch develop
git switch -c feature/input-validation
# Review and implement a meaningful change, then run relevant tests.
git status
git add src/student.cpp tests/unit.cpp
git commit -m "feat: validate student fields and add coverage"
git push -u origin feature/input-validation
# Open a pull request into develop and use the self-review checklist.
```

Never commit .env or access tokens. Use your school-email Git identity. Review all code and cite
external references and any permitted AI help according to course rules.

## Suggested issue backlog

| Issue | Acceptance criteria |
|---|---|
| Repository setup | README, license, ignore rules, branches and board |
| DB design | Schema, constraints, connection and initialization |
| CLI parsing | Commands and flag parsing with help text |
| Student validation | IDs, strings, emails, missing/duplicate options |
| CRUD | Parameterized SQL for all four operations |
| Transactions and errors | Commit/rollback, meaningful errors and logging |
| Docker build | Multi-stage app image, postgres image, private bridge, volume |
| Bash lifecycle | Idempotent start, stop, reset, status, push, pg_isready |
| Automated tests | Unit and integration tests plus actual run evidence |
| CI and image publishing | Verified GitHub Actions, public image and tags |
| Documentation and demo | README, INSTALL, MANUAL, presentation and demo |

Use the GitHub issue template. Link real issues to corresponding PRs and update the
project board as work actually progresses.

## Activity targets from course guidelines

- 20+ meaningful commits
- 8+ issues
- 6+ pull requests
- 5+ code reviews
- 10+ Wiki edits
- 15+ Project board updates

Wiki entries should describe genuine dated work, actual technical decisions, test outcomes,
blockers and next steps. A completed code archive does not establish these activity requirements.

## Submission

The Blackboard submission deadline is **18 December 2026 at 11:59 PM**.

- [x] Create the private repository, `main`, `develop` and a feature branch.
- [ ] Verify the required GitHub activity and self-review evidence.
- [x] Run all tests on a Docker-capable host.
- [ ] Confirm GitHub Actions passes.
- [x] Publish public omarbadubais2/sis-project-app:v1.0 and :latest.
- [x] Verify real Docker Hub URL and update README publication status.
- [ ] Review and understand project, confirm permitted AI assistance.
- [ ] Personalize/verify presentation and rehearse live demo.
- [ ] ZIP entire project as 00210304114 - OMAR - BADUBAIS.zip; exclude .env and secrets.
- [ ] Upload the project to Blackboard by the deadline and verify the submission receipt.
- [ ] Attend the presentation (missing it results in 0 under the provided guidelines).
