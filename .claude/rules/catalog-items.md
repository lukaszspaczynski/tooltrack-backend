---
paths:
  - 'src/server/catalog-schema.ts'
  - 'src/server/case-fold-schema.ts'
  - 'src/server/routes/items*.ts'
  - 'src/server/routes/attributes-store.ts'
  - 'src/server/routes/photo-owner.ts'
  - 'src/server/routes/label-slots-store.ts'
  - 'src/openapi/paths/items.ts'
  - 'scripts/import-qbrick-cases.ts'
---

# Items and cases

## One card for everything owned

`catalog.item` was `catalog.tool`. The catalog began as a tool shed and stopped
being only one: a drill and a washing machine want the same card — a name, a
maker, a model, a serial number, a condition, photographs, a manual, a spec
sheet, an address, the page it was imported from — and every one of those was
already here. A second table with the same twelve columns under another name
would have been the same thing twice.

`kind` is `tool`, `appliance` or `case`. It is **not a category**: a category is
free text and somebody's own word for a shelf, while this is the handful of
sorts the catalog itself behaves differently about. `case` has nothing using it
yet, and is in the CHECK anyway — the boxes are their own table today, and a
constraint that has to be widened on the day of is one more thing to remember
on the day of.

**Only a tool goes in an organizer**, and that is a constraint rather than a
check in a handler, like every other rule of that feature. `organizer_item`
carries a `kind` fixed to `'tool'` and points at `(id, kind)` on the card, so
the database refuses an appliance — and refuses turning a tool that is in a
drawer into one, which is the half a handler check would have missed. Both
arrive as 409s: `ITEM_IS_NOT_A_TOOL` and `ITEM_IN_ORGANIZER`.

The **maker is one column now**. A card used to carry `brand_id` and a `brand`
string beside it, and keeping two spellings of one fact in step took three
mechanisms: matching a typed name back to a row on every write, rewriting the
string on every card when a brand was renamed, and a backfill in the DDL
quietly repairing whatever those two missed. One pointer and a LEFT JOIN — left,
because a card with no maker is normal and an inner join would drop it out of
the catalog. The screens get the name without a second request, which is what
the string was really for, and the colour comes with it: a field the makers
already had and no card ever showed.

Two consequences worth knowing. **An import may create a maker**
(`brandIdForImportedName`): a product page names "Festool" and, with no string
to fall back on, matching-and-pointing-at-nothing would mean reading a maker
and then losing it. A person editing a card picks from the list instead,
because a typo there would otherwise become a maker. And **23503 now means
four things** on the item writers — a missing address, a missing maker, and
either direction of the organizer rule — so the constraint name is read rather
than guessed.

## What an item is

`catalog.tool_attribute` holds the parameters of one item — mains voltage,
speed, chuck, working height — as a name and a value, both free text, `n` rows
per card. Columns on the item would have been a table of mostly nulls: no two
kinds of item share a spec sheet, and a new kind of thing would mean a
migration rather than a row.

The value carries its unit. "230 V" rather than 230 with a unit column, because
half these parameters have no unit anybody agrees on — "SDS-plus", "3 tryby" —
and a number nobody can read is worse than a string somebody can.

They live under the card in the API: `POST /api/items/:id/attributes`, `PATCH`
and `DELETE` on one of them, each answering with the whole item the way a case
answers with itself when a label slot is added. The list at `GET /api/items`
deliberately leaves them out — a grid shows a name, a maker and a condition —
while every single-item answer carries them.

One card cannot list the same parameter twice; the unique index folds case and
trims, and the parser collapses runs of spaces so that "napięcie sieciowe"
cannot slip past it as a second row. `GET /api/items/attributes` is the
vocabulary in use, read from the items themselves like the category list, so
the form can offer what other cards already call the same thing.

## Cases

A case is an item with `kind: 'case'`, and that is the whole of it now:
`catalog.tool_case` is gone and so is `/api/cases/*`. A box had a name, a
maker, a model, a note, the page it was read from and a spec sheet, which is
exactly what a card is — the table was a second description of the same shape,
and the routes were a second description of the same routes.

The ids could not be kept. `tool_case` and `item` were separate sequences, so
case 2 and item 2 both existed and meant different things; the migration
carries the old id on a column across the insert and repoints everything that
referenced a case — the spec sheet, the pictures, the label slots, the
organizers — before dropping it.

`photo_case` went with it, and with it the second set of photo routes. Two link
tables existed because a case was a table of its own; `PhotoOwner` is an id,
`routes/photo-owner.ts` no longer turns a URL segment into a table name, and
"is any other card the home of this photograph" is one question rather than
two.

What a box still has that a drill does not is **where a label goes**.
`POST /api/items/:id/label-slots` answers `409 ITEM_IS_NOT_A_CASE` for anything
else, and that is a fact about the card rather than a check in the handler:
`case_label_slot` carries a `kind` fixed to `'case'` and points at `(id, kind)`,
so the database refuses a drill a place for a sticker — and refuses turning a
box that has slots into something else. An organizer's `case_id` does the same
through `case_kind`. The slots are on every `ItemDetail`, empty for everything
that is not a case, which is what one card type costs and all it costs.

The **importer that reads a box's page** is one of the thirteen in
`importers/index.ts` rather than a registry of its own. An importer reports the
`kind` its pages describe, so `POST /api/items/import` writes a card of
whatever sort the address turned out to be about — which sort of card a page
describes is the page's own answer, not a question the dialog has to ask.

`GET /api/items?kind=case` is the shelf, and `?attributes=1` is what the boxes
grid adds: a card in a grid shows a name, a maker and a condition, but what
somebody scanning a shelf of boxes is choosing between is the outside
measurements and what goes in, and both of those are rows on the sheet. Off by
default, because every other grid would be paying for what nobody reads.

Everything a spec sheet states about a box is a parameter. There were eleven
columns — three outside measurements, three inside, a diagonal, a capacity, a
load, a barcode, a catalogue number — and they were columns because a box is
mostly measurements, until the next kind of box states something else and a
twelfth column is a migration rather than a row. The EAN and the SKU are not
unique, unlike an item's serial number: they identify the product, and owning
two identical cases is normal.

`catalog.case_label_slot` is a size in millimetres, unique per case on the
pair. Both values are NOT NULL and positive — the opposite of the measurements
on the sheet, where absent means "nobody measured" — because a slot with no
width is not a slot.

## Duplicating a card

`POST /api/items/:id/duplicate` is one `INSERT ... SELECT`, so a copy cannot
drift from its original between a read and a write, and the columns are named
once. The serial number is the single field not copied — it is one physical
machine, and the unique index would refuse the second card anyway.

The photo links are copied too (`copyPhotoLinks`), main photo included. That is
cheap because a pairing is a row: the copy shows the same pictures without a
byte being written.

It is offered on every card, boxes included, since there is one set of routes.
