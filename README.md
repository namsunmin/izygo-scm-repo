# IzyGo Software Maintenance & Configuration Management Repository

## 1. Repository Purpose
This repository supports the IzyGo Software Maintenance & Configuration Management (SCM) group project. It provides a controlled location for application source files, verification tests, project reference artefacts, and configuration-management evidence.

## 2. Repository Structure

```text
izygo-scm-repo/
├── src/                          # Application source code (to be added)
│   └── lib/
├── tests/                        # Unit and verification tests
├── docs/
│   ├── source-artefacts/         # Original G02_T27_izygo reference files
│   └── evidence/
│       ├── screenshots/
│       ├── audit-logs/
│       ├── status-records/
│       └── demo-captures/
├── .github/
│   └── PULL_REQUEST_TEMPLATE.md
└── README.md
```

> Note: The supplied `G02_T27_izygo.zip` contains UAT documents, client reflections and a Trello link, but no application source-code directory. Add the group's actual source files to `src/` when available. Do not treat the empty placeholders as application code.

## 3. Source Artefacts
The original files supplied in `G02_T27_izygo.zip` are preserved in `docs/source-artefacts/`. `TrelloLink.txt` contains the group's IzyGo project board link.

## 4. Branching Strategy
- `main`: protected integration branch.
- `change/CR-XX-short-summary`: one isolated branch for each approved Change Request.
- Do not commit CR implementation work directly to `main`.
- Use small, focused commits and include the CR identifier and GitHub Issue reference where possible.

Example:
```bash
git switch main
git pull origin main
git switch -c change/CR-01-fix-validation
git add .
git commit -m "CR-01: fix validation #1"
git push -u origin change/CR-01-fix-validation
```

## 5. Change Control and Traceability
Each Change Request must have a GitHub Issue documenting:
- CR identifier and title
- change description and reason
- scope and affected files
- acceptance criteria
- owner and approval decision

Required traceability:
`CR ID → GitHub Issue → Branch → Commit(s) → Pull Request → Verification Evidence → Merged Commit`

Use `Closes #<issue-number>` in the Pull Request description to link and close the related Issue after merge.

## 6. Pull Request Rules
1. Open a Pull Request from the approved `change/CR-XX-...` branch into `main`.
2. Reference the corresponding GitHub Issue and CR ID.
3. Describe the change and list affected configuration items.
4. Attach or link verification results and evidence.
5. Obtain reviewer approval and pass the agreed checks before merging.
6. Merge the PR, then confirm the Issue and CR status are updated.

## 7. Baseline and Release Tags
Create the initial baseline only after the agreed initial project files have been committed to `main`:

```bash
git switch main
git pull origin main
git tag -a v1.0-baseline -m "Initial baseline before CR-01 to CR-04 simulations"
git push origin v1.0-baseline
```

After all approved CRs have been implemented, verified, reviewed, merged and audited, create the release tag:

```bash
git switch main
git pull origin main
git tag -a v1.1 -m "Verified SCM project release after CR-01 to CR-04"
git push origin v1.1
```

Record the commit SHA associated with each tag in the evidence/status records. Do not create `v1.1` until the final configuration audit has passed.

## 8. Change Request Status
Track each CR using the following lifecycle:
`Proposed → Approved → In Progress → In Review → Merged/Closed`

Record status changes in the GitHub Issue labels/board and the repository status evidence.

## 9. Evidence
Store relevant screenshots, audit logs, status records and demonstration captures under `docs/evidence/`. Evidence should identify the CR, date, related Issue/PR, and the activity demonstrated where applicable.

## 10. Project Board
See `docs/source-artefacts/TrelloLink.txt` for the IzyGo project Trello board.
