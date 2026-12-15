# Architecture

The Node API behind ToolTrack, a catalog of construction items. One card per
physical item, searchable from a phone on site, with three roles deciding who
may look and who may change things.

Runtime state lives in two raw Postgres schemas, `account` and `catalog`.
The web client lives in the sibling `Frontend/` directory and talks to this
API over `/api/*`; it is a separate application and is never imported here.

## Shape of the code

```
src/
├── access/          Roles, capabilities and the route policy. Pure, no I/O.
│   ├── roles.ts         Who holds which capability
│   └── route-policy.ts  Which route needs which capability
├── server/
│   ├── index.ts         node:http server, the routing table, the adapter
│   ├── route-guard.ts   The single enforcement point, runs before any handler
│   ├── db.ts            The Postgres pool
│   ├── *-schema.ts      DDL, applied by scripts/apply-db-schema.ts
│   └── routes/
│       ├── *.ts         Handlers: Request -> Response
│       ├── *-store.ts   All the SQL for one domain
│       └── *-input.ts   Pure body/query parsers
├── i18n/            What an answer says, in Polish or English
│   ├── lang.ts          Accept-Language, placeholders. Pure.
│   ├── catalog.ts       The English side, keyed by the Polish message
│   └── index.ts         t(), and the language of the request in hand
└── version.ts
scripts/
├── apply-db-schema.ts   The only way schema reaches a database
└── ensure-admin-user.ts Creates or repairs the first admin
docs/
├── api.md               The HTTP contract, written for the client
└── data-model.md        The tables and why they look like that
```

## How it works

- **No framework.** A route module exports functions from a web `Request` to a
  web `Response`. `src/server/index.ts` adapts `node:http` to that and holds
  one readable routing table. A handler can be called straight from a test
  with a `Request` built by hand.
- **No ORM.** Raw SQL in `*-store.ts`, always parameterised. The only user
  input that may reach query text is a value looked up in a fixed map (see
  `SORT_COLUMNS` in `items-store.ts`).
- **No migration framework.** The DDL strings in `src/server/*-schema.ts` are
  written to be re-runnable, and `npm run db:schema:apply` applies them.
- **One access decision.** `src/access/route-policy.ts` says what each route
  needs and `route-guard.ts` enforces it before any handler runs. Handlers do
  not check roles. An unclassified route is refused, in every environment.
- **Stores take a pool argument** defaulting to `db()`, so a test hands in a
  recording fake instead of reaching Postgres.
