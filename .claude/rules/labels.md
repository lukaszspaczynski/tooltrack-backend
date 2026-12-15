---
paths:
  - 'src/server/labels/**'
  - 'src/server/routes/label*.ts'
  - 'src/openapi/paths/labels.ts'
  - 'assets/fonts/**'
---

# Labels

Both templates' proportions are copied from the Qbrick stickers, not chosen: a
shelf of old and new labels has to look like one set. `number` is rounded
corners, the number on top, the maker under it, the second maker in a wedge
along the bottom with a white seam. `contents` is Qbrick's `label_tool` —
a white card in a navy frame, pictures filling the top, the organizer's name
over a rule and the item names in caps under it. `pdf.ts` carries the
rounded-rectangle and wedge paths, because pdf-lib's drawRectangle has no
corner radius, and the shared corner radius, because one label rounder than the
next looks like two batches.

How many pictures a `contents` label holds follows its shape — six when it is
at least twice as wide as it is tall, three otherwise, the same test the number
template uses to decide whether to stack the number over the maker. The count
is therefore checked in the route rather than in the parser: the parser knows
the ceiling, only the resolved slot knows the shape.

Both lines of type on a `contents` label can be typed instead of worked out,
and the lower one has a third source: `namesSource` picks the item names,
their models, or the typed `namesText`. A model is what is written on the
machine — "POF 1200 F5" says more about a box than the category name does.
That field becomes a column name, so it is validated against a fixed map on
the way out of jsonb rather than trusted: the same rule as `SORT_COLUMNS`.
An empty `titleText` still means the organizer's name, and an absent
`namesSource` still means what it used to: a text is a typed line, no text is
the item names. Empty as absence rather than as a value is the `brand.color`
convention, and it is what keeps labels made before any of these fields
existed meaning what they meant — a redraw of one still puts the catalog's own
words on.

The `contents` metrics are millimetres measured off a 30 x 40 mm Qbrick
sticker, not shares of the label: matching that sheet is the whole point of the
shape. The taller set of sizes starts at 60 mm, as it does there, and anything
below 40 mm scales all of them down with it so the padding and two lines of
type are not the entire label.

`src/server/labels/` draws PDFs with **pdf-lib**, which is pure JavaScript —
unlike sharp next door, no native build. The two templates take plain data and
draw; `generate.ts` is the only module there that touches the database, which
is what keeps the geometry testable without a catalog.

`assets/fonts/` holds DejaVu Sans because the fourteen fonts built into every
reader are WinAnsi and have no `ł`, `ą` or `ę`. A label carrying a Polish item
name needs an embedded font, and pdf-lib subsets it to the glyphs used.

Sizes come from the case's `case_label_slot` rows and are checked against them
in the route: a label printed at a size the box has no place for is a label
nobody can stick anywhere. The size is then copied onto the label row, because
a PDF that exists is 30 x 40 mm whatever later happens to the list of places.

`print-ready.ts` wraps a finished label rather than drawing into it: it embeds
the page in a larger one and puts the crop marks, the cut line and the measured
bar in the margin. That is why the templates know nothing about printing, and
why `cutLine` is a flag `number` takes rather than something it decides.
`contents` has no such flag: its navy frame is printed at the trim and is
already the line to cut along, so a grey guide under it would only print
twice.

Files live in `<media>/labels`, content addressed like the photos, so two
identical labels are one file and the delete path unlinks only when the last
row pointing at it is gone.

`preview.ts` rasterises the finished PDF to a PNG for the tile in the list —
from the file rather than by drawing a second time, so the tile cannot quietly
disagree with the print. It uses **@hyzyla/pdfium**, which is WebAssembly: the
labels module still needs no native build, and the eleven-megabyte module is
instantiated once for the process rather than per label. The preview shares its
PDF's name with a `.png` on the end, which is what makes it dedupe and get
cleaned up for free — whatever unlinks the PDF unlinks its picture. A render
that fails leaves `preview_path` empty and the label alone: the PDF is the
artefact and the picture is a convenience.

`options` on the row is jsonb on purpose: every template asks for different
things, and a column per template is a column per template forever. The shape
is documented in docs/api.md rather than in the table. It is also what makes
`POST .../labels/refresh` possible: drawing a label again needs nothing the row
does not already hold, so the id, the size and the options survive and only the
file underneath changes.

`labels/sheet.ts` gangs many of them onto A4 and `labels/sheet-layout.ts`
decides where each one goes — pure millimetres, so the packing is argued with
in a test rather than by printing. The margins, the 2 mm gutter and the ruler
are Qbrick's `arkusz_zbiorczy`; the packing is not, and cannot be. Over there
every sticker in a batch is one width, so a page is columns. Here a 200 mm lid
shares a sheet with a 30 mm front, and columns would leave a 170 mm strip empty
beside every front — so it is rows of decreasing height, and anything wider
than the paper goes on sideways.

The sheet draws each label's artwork again with `printReady: false` rather than
embedding the file the label points at: that file carries a margin and crop
marks, and thirty margins is most of a sheet of paper. Whatever is missing from
it — a label whose pictures have gone since, one no page can hold — is written
under the title in red on every page, because the sheet is the only thing the
person printing ever sees and a short one looks complete. The artworks are
parsed a few at a time rather than all at once: each is a whole document in
memory, and two hundred of them at their peak is how a container runs out of
it. Nothing about a sheet is stored — it is a view of labels that already exist, and a stored one would be a
second thing to redraw whenever any of them changed. Copies — Qbrick's
`--kopie`, the same sticker n times on one sheet — are not built; the sheet
draws each label it is given once, and asking for two of one means asking
twice.

`routes/labels.ts` is the same labels seen from outside the organizer that made
them — `GET /api/labels` and `POST /api/labels/refresh`, the shelf rather than
the drawer, standing in the same relation to the routes under an organizer as
the photo library does to a card's gallery. Its SQL is `labels-store.ts`, and
both refresh routes share one loop in `routes/label-redraw.ts`, so a redraw
cannot come to mean two different things depending on which screen asked for
it. The cross-organizer one answers with counts rather than an organizer,
because a selection that spans arrangements has no single one to send back.

That redraw is why `url` and `previewUrl` carry a `?v=`. Both files are served
`immutable` for a year and a label keeps its id when it is redrawn, so without
the checksum on the end a browser would go on showing the copy it cached. The
version is derived in the mapper from the stored path, which is how the path
itself stays ours to change.
