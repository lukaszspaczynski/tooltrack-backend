# ToolTrack Backend

The Node API behind ToolTrack, a catalog of construction items: one card per physical item, three
roles. Node 22 + TypeScript, plain `node:http`, raw Postgres (schemas `account` and `catalog`). Owned by CurmudgeonLabs; a public repo. The web client is the sibling `Frontend/` (`tooltrack-frontend`), never imported here.

- **Product decisions: `docs/CONCEPT.md`** is the source of truth. Never change the author's decisions without consent. Each decision is a `### n.m Title status` heading: list them with `grep -n '^##' docs/CONCEPT.md`, read one with `grep -n '^### 1.2' docs/CONCEPT.md`.
- **Process: [`docs/WORKFLOW.md`](docs/WORKFLOW.md)**: decision rights, backlog, branches and releases (4b), PRs, review by risk, the agent contract. When the author says "continue", pick the next `autonomous` issue. Product work goes through `/idea`, `/concept` and `/plan` in separate sessions.
- **Status and questions:** personal, untracked `docs/STATUS.md` and `docs/QUESTIONS.md` (the repo is public, so no pinned issues; WORKFLOW 5).
- **How the code is built: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)**; the HTTP contract `docs/api.md`; the tables `docs/data-model.md`.
- **Implementation rules: `.claude/rules/*.md`**, loaded with the files they cover: conventions and verification, adding a route and changing the contract, sessions and sign-in, two languages, and one file per feature.

## Conventions

- Files, code, comments, commits, issues and PRs: English. Conversation with the owner: Polish.
- Never add AI attribution: no `Co-Authored-By` trailers, no "Generated with Claude Code" lines.
- Branch from `develop` and PR back to it; never push to `main` or `develop` directly.
- Never read `.env`; `.env.example` lists every variable.

## Commands

- **Gate:** `.githooks/gate <sha>` (the scoped gate; the base comes from `scripts/base-ref.sh`, docs/WORKFLOW.md 4b); the orchestrator runs it beside the review, `pre-push` skips an already green sha.
- **While working:** `node --import tsx --test <changed area's *.test.ts>` for the changed area only, and `npm run typecheck`.
- `npm run lint`: typecheck plus `openapi:check`. `npm run openapi:build` after changing routes or Zod schemas, then commit `docs/openapi.json`.
- `npm test`: the whole suite (comprehensive check, not per push). `npm run format`: Prettier.
- `npm run db:up`, `npm run db:schema:apply`, `npm start` (port 37411; `start`/`dev` set `NODE_EXTRA_CA_CERTS` for the NAC importer).
