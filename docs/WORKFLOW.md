# Workflow

How work happens in ToolTrack Backend. Shared rules: `~/CurmudgeonLabs/agent-kit/core/CORE.md`; this file adds only what is specific to the project.

## 1. Decision rights

| Level                 | Covers                                                                                        | How                                                                          |
| --------------------- | --------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| **Decide alone**      | Implementation, architecture within CONCEPT, tests, refactoring, tooling, bug fixes           | Do it; rationale in the PR description.                                      |
| **Decide and inform** | Unavoidable refinements of the concept                                                        | Record in CONCEPT marked "Claude's decision", mention in the session report. |
| **Ask first**         | Changing a product decision, money, accounts, anything public, irreversible operations, legal | Add to `docs/QUESTIONS.md` (section 5), keep working on other tasks.         |

## 2. Guardrails (never without the author's go)

Force push or direct push to `main` or `develop`; spending money; accounts and third-party settings; publishing; changing the author's CONCEPT decisions; `--no-verify`; merging a release or hotfix into `main`; a breaking change to the HTTP contract (`npm run openapi:baseline`, `.claude/rules/api-contract.md`); anything that reaches a deployed database or the production environment.

## 3. Backlog

GitHub Issues in milestones. Labels: `autonomous`, `needs-author`, `blocked`, `risk:high`, `idea`. "continue" picks the highest-priority open `autonomous` issue in the current milestone.

## 4. Pull requests and review

Review by risk, reports, task size and parallelism follow CORE §4–§7. Review happens on the local branch before the push; after approval and a green gate, `.githooks/cr-push` pushes, opens the PR with one summary comment and squash-merges (`--no-merge` for anything that needs the author's go). Remove the worktree after merge.

## 4b. Branches and releases

The owner's decision of 2026-12-15: `main`, `develop` and release branches, as in rc-racing (its `docs/WORKFLOW.md` 4b). GitHub rulesets back it: a PR is required on `main` and `develop`, and neither they nor `release/**` can be force-pushed or deleted.

- **`develop`** (the default branch) holds all ongoing work. Feature, fix, docs and chore branches start from `origin/develop` and squash-merge into it with `.githooks/cr-push --base develop`.
- **`main`** holds released versions only and receives only release and hotfix PRs, merged with a **merge commit** (never squash or rebase) by the author. Each merge commit is tagged `v<x.y.z>`.
- **Release:** the orchestrator cuts `release/<x.y.z>` from `origin/develop` (`git push origin origin/develop:refs/heads/release/<x.y.z>`); only fixes for that version go on it, each on a `fix/<issue>-<slug>` branch from `origin/release/<x.y.z>`, merged with `.githooks/cr-push --base release/<x.y.z>`. The release PR to `main` is opened with `gh pr create --base main --head release/<x.y.z>` (never `cr-push`, which would rebase the release branch); it needs no issue and no review, as its commits were reviewed. Before it is opened, the comprehensive checks (Agent contract) run on the release branch. After the author merges it and the tag is pushed, the release branch is merged back into `develop` with a PR merged with a merge commit. The release branch is kept: the ruleset forbids deleting it, and the tag marks the release.
- **Hotfix:** `hotfix/<issue>-<slug>` from `origin/main`, reviewed by risk, pushed with `.githooks/cr-push --base main --no-merge`; the author merges it with a merge commit and it is tagged. Then `main` is merged back into `develop` by a PR (`gh pr create --base develop --head main`, merge commit).
- **The gate base** (`scripts/base-ref.sh`): the base given to `.githooks/gate` wins (`cr-push` gives `origin/<its --base>`). Without one: `origin/main` for `release/*` and `hotfix/*`, `origin/release/<x.y.z>` for a branch whose upstream is that release branch, and `origin/develop` for every other branch.
- **No direct pushes** to `main` or `develop`: refused by the deny rules in `.claude/settings.json` and by `.githooks/pre-push`, which also refuses any push to `release/*` except creating it at a commit `origin/develop` holds.

## 5. Communication

This repository is **public** (`lukaszspaczynski/tooltrack-backend`), so there are no pinned "Status" or "Questions for author" issues: session reports and open questions are not for the public. Instead, as CORE §11 does for team repos:

- `docs/STATUS.md`: session reports (done, decided alone, needs the author), newest first.
- `docs/QUESTIONS.md`: questions for the author, answered in batches.

Both are personal files: untracked, listed in `.git/info/exclude`, and listed in `.git/info/worktree-symlinks`, so every new worktree gets them as symlinks to the main checkout's copies. Never commit them and never quote them in an issue, PR or commit.

End of session: `readme-keeper`, then the session report in `docs/STATUS.md`. Issues and labels stay public and are written for the public.

## Agent contract

The generic agents in `~/.claude/agents/` read this section (`grep -n '^## Agent contract' docs/WORKFLOW.md`, then to the next `##`). Keep it short and exact.

- **Product:** ToolTrack's HTTP API, a catalog of construction items (one card per physical item, three roles); Node 22 + TypeScript on a plain `node:http` server, raw Postgres (docker compose), `tsx`, `node:test`, Prettier. The web client is the sibling repo `tooltrack-frontend` and reads `../Backend/docs/openapi.json`.
- **Gate:** `.githooks/gate <sha>`, base from `scripts/base-ref.sh` (4b) (gitleaks scan of the commits since the base; docs-only stops there, except `docs/api.md`, `docs/openapi*.json` and `docs/*.test.ts`; then `npm run typecheck`, `npm run openapi:check` when the route list, `src/openapi/`, a `*-input.ts`, `scripts/build-openapi.ts` or the OpenAPI documents change, and the related tests below); the push after approval: `.githooks/cr-push --base develop` (`--base release/<x.y.z>` for a fix to a release branch, `--base main --no-merge` for a hotfix)
- **Comprehensive checks:** `npm test` (the whole suite) and `npm run lint`; for a change that touches SQL also against the real database: `npm run db:up && npm run db:schema:apply && npm start`, then `curl -s localhost:37411/healthz`. Run on demand: before a release branch is cut or its PR opened, and by the implementer of a SQL change. Use `npm start` or `npm run dev`, never bare `tsx`: they set `NODE_EXTRA_CA_CERTS` for the CA certificate the NAC importer needs (`assets/certs/`). Never in pre-push.
- **Related tests:** `node --import tsx --test <files>`: the colocated `*.test.ts` of each changed file; plus `docs/api-coverage.test.ts`, `src/server/router.test.ts` and `src/openapi/coverage.test.ts` when routes or `docs/api.md` change; `src/server/error-codes.test.ts` for any `src/server/` change (the test scans every file there); `src/server/i18n/catalog.test.ts` for any `src/` change. Tests need no database.
- **Decisions:** `docs/CONCEPT.md`, `### n.m` headings; architecture in `docs/ARCHITECTURE.md`; the data model in `docs/data-model.md`
- **risk:high areas:** authentication and sessions (login, registration, `.claude/rules/auth.md`: "Two doors, one session", password guessing protection in `src/server/login-throttle.ts` and `src/server/client-address.ts`); `src/access/` and `src/server/route-guard.ts`; the DB schema (`src/server/*-schema.ts`, `scripts/apply-db-schema.ts`); password hashing; `TOOLTRACK_BOOTSTRAP_ADMIN_EMAILS`; `.githooks/` and `scripts/base-ref.sh`
- **Review checklist additions:** read the `.claude/rules/*.md` files whose `paths:` match the changed files, and check the change follows them. Always: every route is in `ROUTES`, `HANDLERS` and `RULES` (an unclassified route is refused) and in `docs/api.md`; failures go through `errorResponse(status, code, message)`; `docs/openapi.json` is rebuilt and committed when routes or Zod schemas change; a field a client reads is changed by expand and contract, and `docs/openapi.baseline.json` changes only in a deliberate break with the reason in the commit; SQL is parameterised (only values from a fixed map reach query text); every `t('…')` message has its English in `src/server/i18n/catalog.ts`; `docs/api.http` keeps step with `docs/api.md`.
- **Implementation rules:** in `.claude/rules/` (they load with the files they cover): `conventions.md` (Prettier, comments explain why, alphabetised keys, error classes and status codes, modules under ~250 lines, verification), `api-contract.md` (adding a route, changing something a client already reads), `auth.md`, `i18n.md`, and one file per feature (importers, items and cases, photos, manuals, brands, locations, organizer, labels, search settings). The architecture (no framework, no ORM, no migration framework, one access decision, stores take a pool) is in `docs/ARCHITECTURE.md`. Tests are colocated `*.test.ts` with `node:test` and `assert/strict`; a behaviour change comes with a test.
- **Languages allowed besides English:** Polish in user-facing messages (the keys of `t('…')`), in the Polish definition tables (`search-settings-store.ts`, `cutout-settings-store.ts`), in the text drawn on label PDFs, and in importer fixtures and shop data
- **Branches:** `feat/<issue>-<slug>`, `fix/<issue>-<slug>`, `docs/<slug>`, `chore/<slug>`, from `develop` and squash-merged into it; a fix to a release branch from `origin/release/<x.y.z>`; `hotfix/<issue>-<slug>` from `main`; `release/<x.y.z>` only by the orchestrator (4b)
- **Pull requests:** title in English, imperative, no issue number in the title; the body says what changed and why, and `Closes #<issue>` when there is one. The repo is public: no session state, questions or private paths in PRs.
- **README sections:** default, plus the HTTP contract and OpenAPI, the importers' data, first admin and deployment as they are now
- **Project agents:** none
