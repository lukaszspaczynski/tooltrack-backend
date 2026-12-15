---
paths:
  - 'src/server/search-engines.ts'
  - 'src/server/search-settings-schema.ts'
  - 'src/server/routes/search-settings-store.ts'
  - 'src/server/routes/settings*.ts'
  - 'src/server/photo-search.ts'
  - 'src/openapi/paths/settings.ts'
---

# Search engine settings

`search-engines.ts` is the registry — what each engine is called and what it
needs — and it is pure, because three places have to agree about it. The store
in `routes/search-settings-store.ts` owns the one precedence rule: a credential
saved in the database wins, the environment variable is the fallback. It is
also the only module that reads credentials, and the list it builds for the
screen deliberately cannot carry them.

How many pictures each engine may contribute is per engine and lives in
`account.search_engine.result_limit`, because the engines are not
interchangeable: ten plausible pictures is everything an index has to say,
while a shop's product card holds twenty photographs of the one right machine.
The number is clamped twice — once where it is stored and once where it is read
— against `maxResults` in the registry, which is set only where a provider
documents its own ceiling (Google's `num` above ten is a 400, not more
results). The merged list holds the sum of the shares; capping it at one share
is how a third engine could be switched on and change nothing.

`photo-search.ts` takes the engines and their credentials as arguments rather
than reading configuration itself, which is why its mapping functions are
testable without a network or a database.

`mistama` is the odd one: a shop, not an index, read as HTML rather than JSON.
It costs two requests — find the product card, then take that card's gallery —
and gives back one model shot from every side at full size, which is what a
catalog card wants and what a general image search is worst at. Three rules keep
it honest: the gallery is anchored on the hash in the page's `og:image`, so a
cross-sold item on the same page contributes nothing; a search that finds
nothing is retried on the last two words of the query, because the shop ANDs
every word and a brand it spells differently ("BOSCH" against "Bosch Home &
Garden") matches nothing at all; and a result is used only when its name
answers the query, because the shop ranks _something_ for almost anything and
an answer about the wrong machine looks like a find. The match is tested
against the address as well as the name, since the listing truncates a long
name while the slug carries the model whole. Both halves are pure functions over the
markup, pinned by tests copied from the real pages — a template change there is
the one thing that can quietly break this engine.
