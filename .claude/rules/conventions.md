---
paths:
  - 'src/**'
  - 'scripts/**'
---

# Conventions and verification

## Conventions

- Prettier: single quotes, no semicolons, width 100, trailing commas.
  `npm run format`.
- Comments explain _why_, not what. A comment that restates the line below it
  should not be written; a comment saying which failure a line prevents should.
- Object keys and union members are alphabetised, as Prettier's sort plugins
  and the existing files do. Follow the surrounding file.
- Errors a client can act on get their own class (`EmailTakenError`,
  `SerialNumberTakenError`) and a 4xx. Everything else reaches
  `routeErrorResponse` and becomes a 500, or a 503 when Postgres is the
  problem — never a 401 or a 400.
- Keep modules under roughly 250 lines. Not a hard limit, but a longer file
  should have a reason to stay together.

## Verification

```bash
npm test         # node --test over src/**/*.test.ts
npm run typecheck
```

Both must pass before anything is called done. Tests are colocated as
`*.test.ts` and use `node:test` with `assert/strict` — there is no vitest or
jest here.

For a change that touches SQL, also run it against the real database:

```bash
npm run db:up
npm run db:schema:apply
npm start
curl -s localhost:37411/healthz
```

A recording fake proves the statement we meant to send; only Postgres proves
it parses.
