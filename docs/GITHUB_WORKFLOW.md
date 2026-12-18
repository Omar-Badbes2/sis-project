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

## Implementation and review evidence

The following work took place on 18 December 2026. The repository and its review
links require access to the private project.

| Work | Evidence |
|---|---|
| Initial CLI, database, Docker and CI setup | [PR 1](https://github.com/Omar-Badbes2/sis-project/pull/1) |
| Offline script help and configuration safety | [PR 10](https://github.com/Omar-Badbes2/sis-project/pull/10) for issues 2 and 3 |
| Ownership checks, readiness and recovery | [PR 11](https://github.com/Omar-Badbes2/sis-project/pull/11) for issues 4 and 5 |
| Input boundaries and log privacy | [PR 12](https://github.com/Omar-Badbes2/sis-project/pull/12) for issue 7 |
| Exact student lists, ordering and rollback | [PR 13](https://github.com/Omar-Badbes2/sis-project/pull/13) for issue 6 |
| Local and hosted checklist | [PR 14](https://github.com/Omar-Badbes2/sis-project/pull/14) for issue 8 |
| Reproducible submission archive | [Issue 9](https://github.com/Omar-Badbes2/sis-project/issues/9) |

OpenAI Codex assisted with code changes, testing, documentation and GitHub operations.
The reviews labeled as automated are comments from Codex. Personal review, course
permission for assistance and weekly progress require separate evidence.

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
- [x] Confirm GitHub Actions passes on the implementation and checklist pull requests.
- [x] Publish public omarbadubais2/sis-project-app:v1.0 and :latest.
- [x] Verify real Docker Hub URL and update README publication status.
- [ ] Review and understand project, confirm permitted AI assistance.
- [ ] Personalize/verify presentation and rehearse live demo.
- [ ] Run `make package` from the final commit and verify the submission ZIP.
- [ ] Upload the project to Blackboard by the deadline and verify the submission receipt.
- [ ] Attend the presentation (missing it results in 0 under the provided guidelines).
