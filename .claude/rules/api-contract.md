---
paths:
  - 'src/server/routes/**'
  - 'src/server/route-list.ts'
  - 'src/server/router.ts'
  - 'src/server/error-codes.ts'
  - 'src/server/client-version.ts'
  - 'src/access/route-policy.ts'
  - 'src/openapi/**'
  - 'scripts/build-openapi.ts'
  - 'docs/api.md'
  - 'docs/api.http'
  - 'docs/openapi*.json'
---

# The HTTP contract

## Adding a route

1. Write the handler in `src/server/routes/`, and its SQL in the matching
   `*-store.ts`. Parse the body in a `*-input.ts` function so the rules can be
   tested on their own — as an exported **Zod schema** plus a thin
   `parseWith()` wrapper, because the contract's request schema is generated
   from that object. A rule written as an `if` is a rule the document cannot
   see. Query strings stay hand-written: they clamp rather than refuse, and a
   schema cannot express forgiveness.
2. Add the route to `ROUTES` in `src/server/route-list.ts` — that is where the
   path itself lives, and `compileRoute` turns it into a pattern — and the
   handler to `HANDLERS` in `src/server/router.ts`, keyed by the same string.
   `router.test.ts` compares the two in both directions.
3. Add it to `RULES` in `src/access/route-policy.ts`. Skipping this makes the
   route return 403 — that is the design, not a bug.
4. Document it in `docs/api.md`.
5. Fail through `errorResponse(status, code, message)` from
   `src/server/error-codes.ts`, never by building `{ error }` by hand. A test
   reads the source and fails on one built the old way, because that compiles,
   works, and quietly leaves a client with nothing to branch on. If no existing
   code fits the failure, add one — the name is the failure, not the route.
6. Describe it in `src/openapi/paths/`, or put it in `PENDING` in
   `src/openapi/operations.ts`. One or the other — the coverage test fails
   until a route is in exactly one of the two lists, which is how the spec
   stays honest about its own gaps rather than quietly omitting a route. Then
   `npm run openapi:build` and commit `docs/openapi.json`. A new route is an
   addition, so the compatibility check has nothing to say about it — see
   "Changing something a client already reads" for the case where it does.

`npm run lint` is `typecheck` plus `openapi:check`, so a committed document
that no longer matches the code fails before anyone generates a client from it.
Whether that document is _compatible_ with the last released one is a test
rather than a lint step, because it is a fact about two files in the repo and
`npm test` is where facts about this repo are asserted.

## Changing something a client already reads

The web client is rebuilt from this repo and reloads. The second consumer is
not: a phone carries whatever version somebody installed, and it cannot be
asked to change on the day the API does. So the rule is **expand and contract**
rather than rename in place.

1. Add the new thing. Keep writing the old one.
2. Move the clients over. Mark the old one deprecated in `docs/api.md`.
3. Take the old one out, in its own release.

`Referencja` → `reference_url` is what this is for, and it is also what it
would have caught: the column was added and the parameter deleted in one step,
so a client reading the spec sheet for an address would have found nothing and
shown a card with no update button — no error, nothing to report, just a screen
that stopped working. Done properly, the seeder would have gone on writing the
parameter for one release.

**The check is switched off right now**, and `compatibility.test.ts` says why:
the catalog is being renamed from `item` to `item`, which moves every route
under `/api/items` and is one deliberate break from beginning to end. Left on,
it would fire on every commit of that and be answered by running
`openapi:baseline` without reading the output — which is the habit it exists to
prevent. Turning it back on is `npm run openapi:baseline` and changing one
`test.skip` back to `test`, and it has to happen before anybody builds a client
that ships on its own schedule.

`src/openapi/compatibility.ts` is the part that does not rely on remembering.
It compares `docs/openapi.json` against **`docs/openapi.baseline.json`**, the
contract as last released, and the test fails on anything an installed client
cannot survive:

- a path or a method that stopped answering;
- a property that left a schema, or changed type;
- a request property that became required, or an enum that lost a value;
- a bound that tightened — `maxLength` down is a break even though every field
  is still there.

**Additions are silent**, deliberately. Adding a field, a route or a response
is the safe half of every change, and a check that complained about those is
one people learn to run with their eyes shut.

To break the contract on purpose: make the change, run
`npm run openapi:baseline` **in the same commit**, and say why in the message.
That is the whole ceremony — it makes a break a line in the history rather than
something found later by somebody holding a phone. Nothing else writes that
file, and the build deliberately does not keep it level with the code.

### When adding is not enough

Expand and contract covers a field that moves. It does not cover a field whose
**meaning** changes under a name that stays — and no amount of adding does.

For that, a client says which build it is:

```
X-ToolTrack-Client: mobile/1.4.2
```

`client-version.ts` reads it, and two things follow. The first needs no
configuration at all: **every build is logged the first time it calls**, once,
so "is anybody still on 1.4" is answered by the log rather than by guessing —
which is what decides when the old field may finally go.

The second is `TOOLTRACK_MIN_CLIENT`, a floor per client. Under it the guard
answers **426** with the minimum in the body, before authenticating: a stale
build should be told to update rather than sent to a login screen it will come
back from and fail anyway. The `public` family is exempt, because `/healthz`,
`/api/version` and the contract are how somebody finds out what is wrong with
a build that is too old.

Three things it deliberately does not do. A caller that sends **no header**, or
one it cannot parse, passes — that is every client alive today, and a floor
that refused the unrecognised would take the catalog off the web the moment it
was set. A client **not named** in the floor list has no floor. And the 426 is
derived in `document.ts` from the same policy call the guard makes, rather than
written into eighty-odd operation specs, so the contract cannot claim a route
is exempt when the guard disagrees.
