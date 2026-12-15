---
paths:
  - 'src/server/routes/manuals*.ts'
  - 'src/server/manual-storage.ts'
  - 'src/openapi/paths/manuals.ts'
---

# Manuals

`catalog.manual` holds the PDFs that belong beside an item: the one from the
box, a parts diagram, a safety sheet. Its own table with `manual_item` beside
it, exactly like the photos — a manual describes a model rather than one
machine, so three identical grinders share one file, a duplicated card costs a
link, and deleting a card takes with it only what no other card keeps.

Content addressed by checksum, so the same document uploaded from a laptop and
fetched from the maker's website is one row. That is not a corner case: it
happened on the first end-to-end run.

Three ways in, because that is how a document actually reaches somebody:

- **the bytes**, posted as the body with `content-type: application/pdf`, the
  same shape a photo upload takes;
- **an address**, fetched through `fetchRemoteFile` — the generic half of the
  photo fetcher, with the local-network guard, the redirect re-check, the
  timeout and the ceiling that a server fetching a URL needs;
- **a product page**, read by the same importers that import a whole card.

Whichever way it arrives, `isPdf` looks at the bytes. A content-type header is
a claim by the other side and a `.pdf` on the end of an address is a claim by
nobody: a shop answering an error page under a PDF address is the common case,
and the run that proved this caught exactly that.

An importer says whether it finds any at all — `manuals: true` on bosch-diy,
`false` on mistama — and that flag travels to the screens: the dialog offers
only pages that publish documents, the card hides the "fetch from the maker"
button when its own source has none, and the route refuses such an address by
name rather than fetching a page to report it empty afterwards.

`bosch-diy.ts` is the one importer that finds any, because mistama publishes
none — its product pages have three sections and "Instrukcję obsługi" there is
a line on a packing list. Bosch's download block lists more than one machine's
manuals, so they are filtered by the asset number baked into every file it
publishes: a manual whose number appears in one of this product's pictures is
this product's. Where nothing matches, the card gets no manuals rather than
somebody else's — nobody re-reads a document they believe they already have.

`GET /api/manuals` is the shelf rather than the drawer — every document,
whichever item keeps it, with the cards that keep it rolled up per row. The
same split the photo library makes, and the screen behind it answers the
question a card's panel cannot: which items is this the manual for, and has the
same PDF been uploaded three times under three names. Deleting from there is
not the bin on a card: it takes the file out of the catalog and off every card
at once, which is why the confirmation names them.

The file is served by the manual's own id, `inline`, with two file names in the
`content-disposition`: an ASCII one every client can read and a `filename*` for
the real title. A header is bytes, and "Instrukcja obsługi" cannot be written
in one — which is how the first version answered 500.
