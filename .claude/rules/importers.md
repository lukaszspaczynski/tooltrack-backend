---
paths:
  - 'src/server/importers/**'
  - 'src/server/routes/item-import.ts'
  - 'src/server/routes/page-fetch.ts'
  - 'src/server/image-fetch.ts'
  - 'src/openapi/paths/import.ts'
  - 'scripts/import-*.ts'
  - 'scripts/data/**'
---

# Importing a card from a shop

`src/server/importers/` reads a product page into the shape of a card. The
address decides which script does it — the registry in `importers/index.ts` maps
a host to an importer — and an address from a shop nobody has taught this server
to read is refused rather than guessed at: a card of empty fields is worse than
a refusal, because somebody has to undo it.

Each importer is **pure**. `mistama.ts` takes the page as text and gives back a
product or nothing; the fetching, the writing and the photographs live in
`routes/item-import.ts`. That is what lets the reading be argued with in a test
instead of over the network — a shop redesigns its markup, and the test says
which part stopped matching.

Thirteen scripts so far, and they have almost nothing in common beyond the
contract: a shop publishes schema.org, one manufacturer publishes its own CMS,
another publishes both halves in different places, a fourth names the kind of
item where the others name the machine, the fifth publishes no structured data
at all, and the sixth keeps its specification inside the description. That is the argument
for a script per domain rather than one parser with options — the shapes are
not variations of each other. What they did turn out to share is two small
things, `html.ts` and `attributes.ts`: taking tags out of a paragraph, merging
a parameter the page lists twice, and cutting "(PDF 12.4 MB)" off a title.

What mistama.ts knows about that shop:

- The fields come from the **schema.org Product** in the page's JSON-LD, not
  from the markup around it: name, catalog number, EAN, the whole gallery. The
  markup is the part a shop redesigns.
- The **spec table is scraped**, because the graph does not carry it: a list
  under "Parametry techniczne" where the parameter is the plain text and its
  value is in bold. A bullet that is bold all the way through is a feature, not
  a parameter called nothing, and a value of "-" is the shop saying the field
  does not apply.
- A **parameter named twice** — torque for hard materials and for soft — becomes
  one parameter with both readings. The card cannot hold the name twice and
  neither reading is worth losing.
- The shop writes one maker, "BOSCH". Which line it is — Professional or Home &
  Garden — is in the **breadcrumb**, and the catalog keeps them apart because a
  green drill and a blue one are not the same item to anybody holding one.
- The **category** is the last crumb that names a kind of thing rather than a
  battery platform or the maker's own section. The shop's own narrowest heading
  is as often "Seria 18V" as "Podkaszarki".
- The **model** is the shouted run in the name with the maker taken out —
  "GSB 185-LI". Nothing shouted is nothing written: a model invented from the
  first two words of a Polish sentence would be worse than an empty field.
- `gtin13` becomes "Kod EAN" only when it is thirteen digits. The shop fills it
  with the catalog number on some cards, and a line repeating the one above it
  is worse than no line.

`bosch-diy.ts` reads the maker's own site for the green line. There is no
JSON-LD on it at all: the page is Next.js and everything — name, category, spec
table, gallery, order numbers — is a field in `__NEXT_DATA__`, so nothing there
is scraped out of markup. The component holding it sits under a key that is a
hash of the page, which is why it is found by the models it carries rather than
by its address in the tree.

- The **maker is the site**. bosch-diy.com is one line of one manufacturer, and
  reading it off a breadcrumb would be tea leaves about a fact the address
  already settles.
- The **model is the machine, not the box**: "CityMower 18V-32-300 - Bez
  akumulatora | Bez ładowarki" is one product name and two facts. The part
  before the first separator is the machine.
- A product page offers several **kits** — with a battery, with two, with
  neither — each with its own order number. The one whose number is the page's
  own `sku` is the configuration this address is about; its EAN and its
  contents are the ones that belong on the card, and the others describe an item
  nobody bought.
- Noise and vibration sit behind "Pokaż więcej" as a row of titles and a row of
  values rather than as pairs. Same spec sheet, continued, so they are zipped
  back together.
- Every picture is offered in a handful of widths **baked into the file name**;
  the biggest is kept, because a card is looked at on a phone today and printed
  on a label tomorrow.

Every imported card carries a **`reference_url`**: the address it was read
from. A card that arrived by import is one somebody will want to check against
its source later — the shop corrects a spec, a photograph is added, somebody
asks where "9,400 kg" came from — and three screens read it: the update dialog,
the manuals panel, and the photo suggestions that come from the page rather
than from an engine.

It was a parameter called `Referencja` and it is a column now. A card has
exactly one address and never two, which is what a column says and what a spec
sheet does not; on the sheet it sorted among the voltages and could be renamed
by anybody editing a row. The move is in `catalog-schema.ts`, guarded by the
rows themselves — once they are gone there is nothing left to move.

The importers still only report it, as `sourceUrl`, and the routes write it.

`withoutTracking` cuts the analytics tail before it is stored, and unlike every
other field it is not clamped: half an address is not an address.

`POST /api/items/:id/import` reads a page into a card that already exists. The
split is what the page can know and what it cannot: the maker, the model, the
category, the description, the spec sheet and the documents are overwritten;
the name, the serial number, the condition and the photographs are not — a card
called "Pilarka Janka" was called that on purpose, and a photograph may be one
somebody took themselves.

The parameters and the manuals are cleared and written again rather than
merged, in one transaction for the parameters. A page is the source of truth
for what a machine is, so one the maker has dropped should leave the card;
matching old rows against new ones by name would keep exactly the wrong ones.

`bosch-professional.ts` reads the blue line's own site — the third shape. It
publishes a schema.org Product like the shop does, and leaves out of it exactly
what a card needs most:

- The **spec table is markup**: two cells to a row, and the name carries a
  footnote marker pointing at small print the card has no room for.
- The **category is in the analytics payload**. An odd place to read it from
  and the only one that has it: the JSON-LD carries no category, and the
  breadcrumb markup on this site is a list of empty names. The last entry is
  the product, so the one before it is what it is a kind of.
- A **document is titled by its own link** rather than by the heading above it.
  The heading says "Instrukcja obsługi" for all of them; the link says which
  machines each one covers — "Instrukcja obsługi | GBH 18V-26, GBH 18V-26 F" —
  and that is what tells two apart on a card. Unlike the DIY site, this page
  lists only its own product's files, so there is nothing to filter out.
- The **brand needs no mapping**: the page writes "Bosch Professional", which
  is what the catalog calls it. The model is the name without the "PRO" in
  front, because the line already lives in the brand.

`skil.ts` is the fourth. Its Product names the **kind** of item — "Szlifierka
taśmowa" — and keeps the machine's number in the sku, so the card is named for
both: one of those is three of the items in the shed and the other is none of
them until somebody remembers what it is. The spec table is Magento's own, the
category is again only in the analytics payload (the narrowest `item_categoryN`
this time), and a document is titled by the `title` attribute of its link
rather than by the text, which carries the arrow icon's own name along with it.

Its gallery is served twice, once under `/cache/<hash>/` at whatever size the
page wanted and once at its own address. The catalog keeps the second: the hash
belongs to a layout that will change.

`stanley.ts` is the fifth and the plainest: no schema.org, no CMS payload, no
analytics category — a Drupal page with the facts in its markup. The name is
the heading, the category is the last breadcrumb that is not the product, the
spec table is a table, and a picture is kept without the `?resize=` the layout
asked for. A page with a heading and no spec table is refused: on this site
that is a category page or a redirect, not a product.

It is the second source declaring `manuals: false`, and for a different reason
than mistama's. The page links one EU declaration and loads its actual manuals
from `/pdp/get-manuals/<nodeId>` after rendering. An importer is handed one
page and makes no requests of its own, so what this one can promise is what the
page itself says — and it says none. Reading that endpoint would mean a second
fetch, which is a change to the contract rather than to a script.

`lidl.ts` is the sixth, and where PARKSIDE is sold. Its Product carries the
name, the pictures and the numbers, while everything a person would call a
specification lives **inside the description**, as a table somebody typed in a
rich-text editor — every name ending in a colon because that is how it was
written. The downloads block is a table too, so the reading stops at a row
whose columns are a language and a file name.

Two small things it settles: the brand arrives as "PARKSIDE®", and the ® is the
shop being careful about a trademark rather than part of a name — left in, it
would sit in the catalog beside the right one for ever. And the one document
has no title at all, only a file and a language, so the card calls it "IAN
525250 (PL)", which is at least what somebody would search for.

`nac.ts` is the seventh, and the first page built on WordPress — which means
there is no Product anywhere: every page on the site is a post, and the SEO
plugin duly calls a garden shredder a **BlogPosting**. What the theme gives
instead is anchors. The page links its own sections, so `#parametry` is where
the specification is (a list of `em`/`strong` pairs rather than a table),
`#opis` is the prose, and `#galeria` bounds the carousel — which matters,
because further down the page are photographs of four other machines.

Three things it settles. The heading is written in two parts, the kind of item
and then the model in a span of its own, and that span is **how a product page
is told from a shelf**: `/kosiarki/` is a post too, and reading it would make a
card of empty fields. The documents are the icon boxes that link a PDF, which
leaves out the rating plate (a JPG) and the catalogue in the navigation (every
machine NAC makes). And "212 cm<sup>3</sup>" is a unit the page writes as
markup: tags out, it would reach the card as "212 cm 3".

One thing about this source is not in the script at all. The host **serves an
incomplete certificate chain**, and Node — unlike every browser — will not go
and fetch the link it is missing, so `fetch` fails the handshake and the route
can only report a page it could not reach. The missing intermediate is in
`assets/certs/`, and the `start` and `dev` scripts hand it to Node through
`NODE_EXTRA_CA_CERTS`. It has to be the whole process rather than the one
request, because the photographs and the PDFs are a dozen more fetches to the
same host. Run the server by something other than its npm script and this
source, alone among the seven, will look broken.

`gardena.ts` is the eighth, and the first Salesforce Commerce Cloud store. Half
of it reads a schema.org **Product** — the name, the maker, the article number,
the gallery, and the breadcrumb, which is inside the graph rather than in the
markup — and half **scrapes**, because everything a person would call a
specification is rows of two divs under a tab, printed twice so that a wide
screen and a narrow one each have one. `mergeDuplicates` keeps one of each.

Three things it settles. The **model starts at the first word with a digit** and
runs to the end, because "inox automatic" is part of what the machine is called
rather than a description of it — and it stops at an en dash, since "– zestaw z
akumulatorem" is which box it came in. The **barcode is the page's own row**
(`GTIN-13/EAN`), so nothing adds a second one. And a **photograph is taken
without the query string**: `?height=520&width=750` is the layout talking, and
dropping it is the difference between ten kilobytes of WebP and the two-megabyte
file itself.

It is the third source declaring `manuals: false`, for stanley's reason rather
than mistama's: the only PDFs on a product page are the shop's own terms of
sale, and the documents for the machine are fetched after the page renders.

`qbrick.ts` is the ninth, and the one that does not read a machine at all:
qbricksystem.com sells boxes, so it reports `kind: 'case'` and the import route
writes a card of that sort. It had a registry and a route family of its own
while a case was a table of its own; the shape an importer answers with is one
shape now, and **which sort of card a page describes is the page's own answer**
rather than a question the dialog has to ask. Its page is one small table where
every unit is written into the value — `450 [L] x 322 [W] x 126 [H] mm` — and
all thirteen rows become parameters, because a box is mostly measurements and a
measurement is a row.

Its **model is the heading without "Qbrick System" in front of it** — "PRO
Drawer 3 Toolbox 2.0 Expert". It was the word after SYSTEM, which reads like a
model and is not one: every Qbrick in a workshop is a PRO, so six cards carried
the same model and neither the filter nor a printed label could tell two of
them apart. The range is still read (`lineOf`), because it is the one token in
a shouted heading that is capitals on purpose and has to survive the
title-casing.

`ceneo.ts` is the tenth, and the first source that is neither a shop nor a
maker: the price comparison site, which is where the RTV/AGD half of the
catalog is read from — an appliance's maker publishes a marketing page and the
shops publish a price, and it is Ceneo that publishes the spec table. A
schema.org Product carries the name, the maker and the gallery, and the
specification is a table of groups under `#productTechSpecs` where half the
names carry a "?" with a paragraph of advice behind it, cut before the tags are.

- Ceneo lists tools, boxes and appliances alike, so unlike every other source
  **the kind is not a fact about the site**. It is read off the
  `product:category` path in the head: tools, the workshop and the garden are a
  tool, boxes are a case, and the rest — the washing machine, the television —
  is an appliance. The head's path is preferred to the breadcrumb because the
  breadcrumb goes one step further, to a filter such as "Automatyczne".
- The site states a **model** in the spec table, and it is the model when it
  has a number in it — "DCD796P1". When it does not — "LatteGO" — it is the
  line, and the model is the run of letters and digits in the name that is
  neither a wattage nor a voltage: "EP2231/40".
- The **source address kept is the product's own**, `og:url`, rather than what
  was pasted: a link copied off the spec tab ends in `#tab=spec`.
- No manuals: the site links to shops, not to documents.

`bosch-home.ts` is the eleventh, and the first maker's site for the RTV/AGD
half: bosch-home.pl, where the fridges and the dishwashers are. A Next.js page
like bosch-diy.com, but this one publishes a **schema.org Product with the
whole spec sheet inside it** — every row an `additionalProperty` with a name, a
value and a unit — so nothing is scraped out of markup. The maker is "Bosch",
neither the green line nor the blue one.

- The property list is **two lists in one**: the spec sheet, and the feature
  tiles written as a property whose name is a headline with a colon in it and
  whose value is a paragraph of marketing. A headline is not a parameter, so
  those become the notes, and the colon is what tells them apart.
- A **unit is a separate field** on the page and part of the value on the card,
  and a name that already said it — "Masa brutto (kg)" — loses that.
- The **documents are the one thing not in the Product**: they sit in the
  framework's payload as `technicalDocuments`, JSON inside a string with its
  quotes escaped, cut out by matching brackets. The energy label, the EU data
  sheet and the legal notices are left there — paperwork rather than documents
  about the machine.
- The **line drawings** the Product lists after the photographs are
  installation diagrams drawn for a family, filed under another model's number,
  and stay off the card.
- A machine the maker no longer sells is filed under **no category** — its
  breadcrumb is "Produkty > KAD90VB20" — and then the short description without
  its series says what it is.

`electrolux.ts` is the twelfth, and the second maker's site for the RTV/AGD
half. A Next.js page whose payload is **plain JSON in `__NEXT_DATA__`** rather
than a string with its quotes escaped, so it is parsed once and walked, and
the components in it — `FullSpecification`, `DocumentsContent`, the benefit
tiles — are **found by name**: where a section sits in the tree is layout, what
it is called is the contract. The schema.org Product beside it carries the
identity: name, maker, category, model (`sku`), PNC (`mpn`) and EAN.

- The spec sheet's first group, "Funkcje", is **written differently from the
  rest**: the whole row is in the label, "Maksymalny wsad: 8 kg", and some
  rows have no colon because they are things the machine does rather than
  parameters. Those are features and go to the notes.
- A **unit in brackets** on the label, "[kg]", moves to the value — unless it
  has a colon in it, "[godz.:min.]", which is a format and stays.
- The documents are on the payload with lower-case names and one address
  written `Https://`, which a browser forgives and a URL parser does not. The
  energy label and the EU information sheet stay on the page.
- The site's edge **closes the stream on a user agent with an address in it**,
  which is why `USER_AGENT` in `image-fetch.ts` says "(item catalog)" and
  nothing more, and why the page fetcher and the search engines send the same
  one: a page fetched under one name and its pictures refused under another
  was a card with no photographs and no error.

`x-kom.ts` is the thirteenth, and the third shop: the electronics shop, which
the catalog files with the appliances — a television is the example the kind
was named for. A schema.org Product and a BreadcrumbList carry the identity
and the category; everything else is in the page's **state, assigned to a
window property** — `window.__INITIAL_STATE__['app'] = {…}` — plain JSON after
an assignment, cut out by matching braces and read under the product's own
number, which is the first thing in the address.

- The shop keeps the **model apart from the maker**: `name` is "UE50NU7402"
  where `fullName` is "Samsung UE50NU7402", and the maker's own code
  ("UE50NU7402UXXH") is a parameter the sheet does not carry.
- Every picture comes with a **size template**, and the size the page shows is
  not the largest there is: `product-original` is 900 px where the Product's
  own addresses are 617.
- The description opens with a box inviting a phone call, marked for the
  shop's own layout as `Xkom_Only`, and is cut on that mark.
- The page carries Cloudflare's passive challenge script and was served whole
  to the server's user agent; a search page answered 503 once. If the shop
  starts challenging, the import will fail with `PAGE_UNREACHABLE` rather than
  with an empty card.

`withoutTracking` cuts the analytics tail off an address before it is written
down — `?_gl=…&utm_source=…` says nothing about the product, and the card would
otherwise show it as its source for ever after.

The page's own limits are not the card's, so `fitToCard` cuts every field to
what the column takes rather than failing an import somebody is watching. It
also throws out a measurement that reads outside what a box can be: those were
CHECK constraints while they were columns, and free text has no CHECK, so a
page stating 495000 mm is a page with a decimal point in the wrong place. A
value that is not one number — "1770x910x720 mm" — is not a measurement it can
judge and stays as written. The
serial number is deliberately left blank: it identifies one physical machine,
and the page describes a model.

The pictures go through `importPhotoLinks` and the manuals through
`saveManualFromUrl` — the same paths a pasted address and a ticked search
result take, so a file arriving with a whole card is fetched, checked and
refused on exactly the terms it would be on its own. Sixteen of them is around a dozen seconds of one
request — the ceiling is twenty, which is what keeps that from becoming a
minute.
