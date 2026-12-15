---
paths:
  - 'src/server/photo-*.ts'
  - 'src/server/image-*.ts'
  - 'src/server/cutout-*.ts'
  - 'src/server/routes/photo*.ts'
  - 'src/server/routes/cutout-settings-store.ts'
  - 'src/server/routes/media*.ts'
  - 'src/openapi/paths/photos.ts'
  - 'scripts/convert-photos-to-png.ts'
---

# Photos

`catalog.photo` holds what a photo is; `src/server/photo-storage.ts` holds
the bytes, in a directory keyed by checksum. Three modules exist because each
answers a different question, and all three are pure enough to test:
`image-metadata.ts` (what is this file, really — the upload gate),
`image-fetch.ts` (may we fetch this URL — the SSRF gate), `photo-search.ts`
(where do suggestions come from) and `photo-edit.ts` (the AI cutout). Every
outbound request in the server goes through one of those three.

A `catalog.photo` row is one **picture**, once — `checksum` is unique. Which
cards show it lives in `photo_item`, because the same photograph legitimately
illustrates several cards — an item and the case it lives in, for one. Carrying
the owner on the photo row would mean a row per card, and with it a copy of the
attribution, the source and the cutout lineage, which then drift apart.

A link table rather than a polymorphic `(owner_kind, owner_id)`: the foreign
key is real, so deleting a card takes its links with it. Being the **main**
photo lives on the link, not on the picture — the same photograph can head one
card and sit fourth on another.

Every photo route and every function in `photos-store.ts` takes a `PhotoOwner`,
which is an id. It carried a kind as well, and `routes/photo-owner.ts` turned a
URL segment into a table name with the same fixed-map trick as `SORT_COLUMNS`,
because a case was a table of its own under its own paths. One card, one table,
one set of paths — the type stays because thirty-odd signatures read better
saying whose pictures they mean.

Two consequences worth knowing before changing the delete paths. Taking a
picture off a card removes the link and then deletes the picture **if nothing
else holds it**, because a bin on a card has to mean the photograph is gone
rather than that it moved to a library nobody asked to fill. Deleting a whole
item or case does the same through `dropOrphanedPhotos`, which is application
code on purpose: a foreign key cannot say "delete the parent when its last
child goes".

Three things hold a picture: an item, the case it lives in — both cards now —
and **a maker whose logo it is**. `photo_brand` cascades on the photo, so a rule that only knew about
cards did not fail — it quietly took the logo off a brand that had nothing to
do with the card being deleted. `exclusivePhotoIds` asks the same three holds
before the fact, which is what a delete confirmation shows: "and its
photographs" is not something anybody can weigh without a number, and the
number is not the size of the gallery when another card shows half of it.

Previews live in their own directory with a TTL (`photo-storage.ts`), apart
from the photos on purpose: a directory nothing in the catalog points at can be
swept without asking whether a file is still needed. The sweep runs at startup
and on an unref'd timer as well as when a preview is written, so the last
previews of an afternoon do not wait for the next person to use the feature.
Keeping a preview copies
it into the photo store, where nothing sweeps it.

A cutout is an added photo, never an edit in place: `source: 'edit'` and
`derived_from` pointing at the original. That is what makes the feature safe to
press.

Which method runs, and the keys behind it, are settings owned by an admin —
`routes/cutout-settings-store.ts`, with the same precedence rule as the search
engines. `photo-edit.ts` and `cutout-local.ts` read no configuration of their
own; it arrives as an argument, which is what keeps their logic testable.

`image-convert.ts` is the only module that decodes or encodes a picture, and
everything stored goes through it: one format on disk (PNG), one decoder to
reason about. It uses **sharp**, which is a native dependency with prebuilt
binaries — a deliberate reversal of the earlier "no native dependencies" rule,
made when the pure-JavaScript decoder turned out not to read WebP, which is
most of what an image search returns. The sibling project this repo's
conventions come from uses sharp for the same reason.

The cutout routes come in two families: one under a card
(`/api/items/:id/photos/:photoId/cutout/…`) and one under the picture itself
(`/api/photos/:id/cutout/…`). The second exists because the first cannot answer
for a picture that is on no card — a **brand's logo**, which never will be, and
anything still on the unassigned shelf — and a logo is the picture most worth
cutting a background out of. `runCutoutPreview` and `keepCutout` in
`routes/photos.ts` are the whole of the work; the two families differ in where
the preview is readable from and whether what is kept is linked to a card, so
those arrive as functions rather than as a second copy of the logic.

`cutout-local.ts` is the default method: a pure function over RGBA bytes
(background flood from the border, closing, largest component, crop) with
`image-convert.ts` on either side of it. It refuses unsuitable photos with
`PhotoNotSuitableError`, which the route answers as 422; a missing or failing
AI service is a different error and a different status.
