---
paths:
  - 'src/server/routes/auth*.ts'
  - 'src/server/login-throttle.ts'
  - 'src/server/client-address.ts'
  - 'src/server/route-guard.ts'
  - 'src/server/account-schema.ts'
  - 'src/access/**'
---

# Sessions and sign-in

## Two doors, one session

A session is a row in `account.session`: an opaque token, stored only as its
SHA-256, with an expiry. There are two ways to present it and they are not two
models.

- **The cookie**, set by `POST /api/auth/login`. `httpOnly`, so no script on
  the page can read it — which is why `login` deliberately does not answer with
  the token as well. A token in a response body is a token an XSS can take.
- **`Authorization: Bearer`**, from `POST /api/auth/token`, which answers with
  the token and sets no cookie. For a client with no page and no cookie jar
  worth depending on, which is what a native app is.

`sessionTokenOf` is where the two meet, and the header wins when both are
present: a client that has been given a token means to use it, and a stale
cookie from the same host should not quietly authenticate as somebody else.
Everything downstream — the guard, revoking, disabling an account, changing a
password — sees one session and does not know there are two doors.

Both doors share the login throttle, on purpose. A limit guarding one of two
ways into the same house is one a caller walks around.

The expiry **slides**: `authenticateRequest` pushes it out on every request, in
the same `UPDATE` that was already writing `last_seen_at`, so it costs nothing.
`LEAST` caps it against `created_at + SESSION_ABSOLUTE_TTL_DAYS`, because a
session that renewed itself for ever would mean a token taken silently is good
for ever as long as whoever took it keeps using it.

`GET /api/auth/sessions` and `DELETE /api/auth/sessions/:id` are what make a
lost phone recoverable without changing a password, which revokes everything
including the browser. The `device` label is the client's own string, shown on
that list and **never** read while authenticating.

## Guessing at a password

`login-throttle.ts` counts failed sign-ins, per e-mail and per address, and is
the only rate limit here. It is the only route that needs one: everything else
asks for a session first, so an unauthenticated caller can be refused but not
made to work.

Four decisions in it are load-bearing, and each is the kind that looks like a
detail until it is wrong.

- It counts what was **submitted**, before any lookup. An e-mail with no
  account has to be refused exactly like one that has an account, or the two
  answers are a way to list who is registered here — the same leak the single
  401 exists to close.
- Being refused **records nothing**. A block that renewed itself on every
  rejected attempt would let one guesser hold somebody's account shut for as
  long as they cared to, which is a denial of service dressed as a defence.
- A success clears the **e-mail** counter and not the address one. Clearing
  both would mean anybody holding one valid account could reset their address
  counter whenever it filled and carry on guessing at everyone else's.
- The address comes from the **socket** (`client-address.ts`), never from the
  Request the handler sees. Its headers are the caller's. `X-Forwarded-For` is
  read only under `TOOLTRACK_TRUST_PROXY`, and then the **last** entry, because
  a proxy appends the peer it saw and anything to the left is what the caller
  wrote.

In memory rather than in a table: the rows would be written by unauthenticated
requests, so the attacker would choose how many. The cost is that two replicas
mean two counters. One container is the deployment; the module is the place to
change if that stops being true.
