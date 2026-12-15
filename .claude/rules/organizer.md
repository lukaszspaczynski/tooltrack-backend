---
paths:
  - 'src/server/organizer-schema.ts'
  - 'src/server/routes/organizers*.ts'
  - 'src/openapi/paths/organizers.ts'
---

# Organizer

`catalog.organizer` is one arrangement — a case, a name and an ordinal number —
and `catalog.organizer_item` says which items are in it. Every rule of the
feature is a constraint rather than a check in a handler:

- one case per organizer, several organizers per case (a toolbox with three
  drawers is three arrangements of the same box) — a `case_id` column with
  `ON DELETE CASCADE`, so deleting the box takes the arrangements;
- an item is in at most one organizer — a **unique index on `item_id` alone** in
  the link table, which is what "1:1 from the item's side" means in SQL;
- deleting an item takes it out — `ON DELETE CASCADE` on the other end.

The link table rather than an `organizer_id` on the item is deliberate:
`catalog.item` knows nothing about organizers, and removing the feature would
not touch an item card. The same reasoning as the photo links.

`GET /api/items?inOrganizer=false` is what the wizard offers in its second
step. It is a filter on the item list rather than an endpoint of its own,
because "items not in an organizer" is a question about items.

The list query pulls the case, its main photo, and every item with its own in
one statement — a screen of twenty organizers would otherwise be forty-one
requests. Watch the shape of it: the window count has to sit between the column
list and the `FROM`, which is why those are two constants and not one.
