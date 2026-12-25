# Smelter

What the Smelter does: the process a smelter image runs. It keeps a vector
index, which the Librarian searches, in step with the record. And where a
resource's text has to be derived, as a PDF's has, it derives it and adds it
to the resource as its anchored text. It follows the record, and does
something with the events that change what the index holds. For a resource it
gets the text, cuts it into chunks, has each chunk embedded and puts them in
the index, and says what it decided. For an annotation it embeds the text the
annotation quotes. A resource it has no cursor for when it starts it starts by
a reconcile, which repairs what the index lost. What the record is, and what
the Archivist answers, is [ARCHIVIST.md](./ARCHIVIST.md); what the bus
carries is [EVENT-BUS.md](./EVENT-BUS.md).

A Smelter written in another language does what is written here. If the code
deviates from it, the code is wrong, or this document is wrong and is
corrected deliberately. There is no third option.

**How this document is held.** Each rule ends with *Held by* and what fails
when a Smelter breaks it. `smelter/<case>` is the file `<case>.ml` of the
smelter conformance suite
([`conformance/ocaml/smelter`](../conformance/ocaml/smelter/README.md)),
which starts a Smelter as a process behind a real gateway and a real
Archivist, records through the Archivist, plays its embedding provider, and
reads the index back from a real database: the same cases judge every
implementation. A path names a test. Some are runners of a case table, which
every implementation runs through its own code:
[`definitions/tables/vectors/payload_cases.ml`](../definitions/tables/vectors/payload_cases.ml)
and
[`definitions/tables/vectors/store_cases.ml`](../definitions/tables/vectors/store_cases.ml),
what a point of the index is and what the index answers;
[`definitions/tables/smelter/reconcile_cases.ml`](../definitions/tables/smelter/reconcile_cases.ml),
the work a start plans;
[`definitions/tables/smelter/extraction_cases.ml`](../definitions/tables/smelter/extraction_cases.ml),
what each kind of PDF becomes; and
[`definitions/tables/text/chunk_cases.ml`](../definitions/tables/text/chunk_cases.ml),
how a text is cut. The others are tests of Xynolog's own Smelter. A rule
marked "Held by no case" is one nothing checks. Nothing checks the names
themselves: that a case or a test named here exists, or that each case of the
suite is named by a rule.

**The index is a projection, and not a copy.** The record is the system of
record: every point of the index can be made again from the record and the
files it names. The index can be cleared, and a Smelter that starts
afterwards fills it again. An anchored text the Smelter added is no part of
the index: it is in the record and committed with the knowledge base, as
whatever anybody adds is.

## Settings

A Smelter reads its settings from a configuration document, the protocol's
[`SmelterConfig`](../definitions/schemas/smelter/smelter_config.ml), at
the path its `--config` flag names. The document is resolved: every address in
it is literal, every credential is named by the variable that holds it, and the
Smelter defaults nothing it leaves out. It states the knowledge base it serves ([`KbIdentity`](../definitions/schemas/components/schemas/kb_identity.ml): its name and domain, which its telemetry names it by, and which the knowledge base at its gateway must say it is before the Smelter reaches its index: [Boot](#boot)); the
gateway's URL; the issuer the Smelter's service account signs in at; where
the Archivist is, for a resource's bytes; the embedding provider
([`EmbeddingConfig`](../definitions/schemas/embedding/embedding_config.ml):
its kind, its model and where it is reached, with the name of the environment
variable that holds its key, for a provider that takes one); the vector index
([`VectorsConfig`](../definitions/schemas/vectors/vectors_config.ml): its
kind, and what that kind needs to be reached, with the name of the variable
that holds the token the Smelter presents to it); the two numbers a text is cut
by, a chunk's size and how far one chunk overlaps the next; how many PDFs it
works on at once; the file it keeps its cursors in
([`CursorsPath`](../definitions/schemas/components/schemas/cursors_path.ml): a file
of its own disk, never of the knowledge base); the port its health answers
on; and how it logs.
Whoever starts a Smelter writes it: the launcher for the Smelter it starts,
and anyone else to the same schema.

- **Started with no `--config`, with a path it cannot read, or with a document
  that is not the schema's, it refuses to start,** and says which:
  `unnamed`, `unreadable`, `not-json` or `invalid` of
  [`definitions/tables/service_environment/boot_refusals.ml`](../definitions/tables/service_environment/boot_refusals.ml).
  A document that is not the schema's is refused for its first fault, by the
  way to the member at fault and why it is one, and never by a value found
  there. *Held by `smelter/tests/boot.rs` and `images/packages/rust/core/tests/read.rs`.*
- **Without the gateway's URL, the issuer, the Archivist's address, the
  vector database's host or the variable its token is in, the embedding
  provider's kind, model or address, how many PDFs it works on at once, or
  the file of its cursors, it refuses to start,** and names the member that
  is missing. *Held by `images/packages/rust/core/tests/read.rs` and `smelter/boot`.*
- **An index that lives in one process's memory is refused.** Nothing else
  could search it. *Held by `smelter/tests/boot.rs`.*
- **Its service account is `XYNOLOG_OIDC_CLIENT_ID` and
  `XYNOLOG_OIDC_CLIENT_SECRET` in its environment** ([Environment](#environment)).
  With either missing it refuses to start, and names what is missing.
  *Held by `smelter/tests/boot.rs` and `smelter/boot`.*
- **An embedding provider's key is read from the variable its document
  names.** With that variable unset it refuses to start, and names the
  variable. *Held by `smelter/tests/boot.rs`.*
- **Its token for the vector index is read from the variable its document
  names, `vectors.tokenEnv`.** With that variable unset or empty it refuses
  to start, and names the member of the document and the variable.
  *Held by `smelter/tests/boot.rs` and `smelter/boot`.*

## What it follows

A Smelter signs in as its service account, and is that one agent, whatever
model it embeds with. It reaches the bus through the
gateway, and reads bytes, annotations and the record by position from the
Archivist.

- **It follows the record as every follower of the record does**
  ([TRANSPORT-CONTRACT.md § What repairs a passing frame](./TRANSPORT-CONTRACT.md#what-repairs-a-passing-frame)):
  a cursor for each resource's log, moved only by one; a delivered event
  taken as a hint, a gap read from the Archivist's
  `GET /events/resources/{resourceId}`; every event of the record received; a
  sweep, from the Archivist's `GET /events`, at its start and each time its
  stream opens after a drop; a refused event taken as nothing and counted,
  and a failed one stopping its resource's log until the next sweep. It
  follows the resources' logs and no others (`follows` in
  [`definitions/tables/smelter/applied.ml`](../definitions/tables/smelter/applied.ml)):
  nothing in the vocabulary's log, a principal's or a conversation's changes
  what the index is made of. A message of a conversation, and a text a
  model was given, are resources, and are indexed as any other is, from their
  own logs. Its cursors are kept in the file its document names,
  each by its log's name.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **The events of the record that do something are those
  [`definitions/tables/smelter/applied.ml`](../definitions/tables/smelter/applied.ml) lists**
  ([What each event does](#what-each-event-does)). Every other event is taken
  as nothing. *Held by `smelter/follow/tests/applied.rs` and `smelter/follow/tests/smelter.rs`.*
- **A resource no cursor names when it starts is started by a reconcile**
  ([Reconcile](#reconcile)), and followed from its last event as the record
  listed it before the reconcile read anything. One first met after the
  start is a new one, and is taken from its first event. An index made
  anew at boot has the Smelter forget its cursors, so that every resource
  is started by a reconcile.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/reconcile`.*
- **A resource's events are taken a run at a time,** and within a run the
  `mark:added` events that follow one another have one turn, whose quotes are
  embedded in one batch ([Order](#order)).
  *Held by `smelter/follow/tests/smelter.rs`.*
- **It reads what the record holds from the Archivist, over the bus:** a
  resource's description (`browse:resource-requested`) and the catalog of
  resources that are not archived (`browse:resources-requested`, 200 to a
  page). It opens no file of the record.
  *Held by `smelter/follow/tests/smelter.rs` and `images/packages/rust/service/tests/catalog.rs`.*
- **It reads a resource's bytes from the Archivist's own
  `GET /resources/{id}/content`, as its service account, and takes them as
  they are stored.** The checksum it works by is of exactly those bytes. It
  reads a resource's annotations the same way, from
  `GET /resources/{id}/annotations`: their number follows the document's, so
  they are no bus read.
  *Held by `images/packages/rust/service/tests/archivist.rs` and `smelter/follow/tests/smelter.rs`.*
- **It answers no command, and emits one signal,** `smelt:settled`
  ([What it decides](#what-it-decides)).
  *Held by `smelter/follow/tests/smelter.rs`.*
- **It writes the vector index and its cursors' file, adds anchored texts to
  resources, and writes nothing else.** The only events that are its are the
  `yield:representation-added` of the texts it added
  ([The anchored text](#the-anchored-text)).
  *Held by `smelter/follow/tests/smelter.rs`, for what it emits, and `smelter/pdf`, for whose the event is; that it writes nothing else is held by no case.*

## What each event does

A Smelter takes from an event which resource or annotation changed. What a
resource's points are made of it reads afresh: the resource's description, as
the Archivist answers it then, and its text. A resource's bytes and its media
type are its display's
([ARCHIVIST.md](./ARCHIVIST.md#how-each-event-changes-the-views)). What is
indexed is the display's text, which is its bytes decoded or the resource's
anchored text, whatever other representations the resource holds.

- **`yield:created` and `yield:updated` index the resource**
  ([Indexing a resource](#indexing-a-resource)).
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **`yield:representation-added` indexes the resource where the
  representation it adds is the display or an anchored text, and changes
  nothing where it is another.** Any other file added beside the display is no
  text of the resource's, and nothing is read for it. An anchored text is its
  text, whoever added it, so what search finds is what a reader reads. A
  resource the index already says was made from that text, as points or as a
  skip, is left as it is, and nothing is signalled. So the event of a text the
  Smelter added itself, which it indexed as it added it, changes nothing.
  *Held by `smelter/follow/tests/smelter.rs`, by `smelter/index` for a file added beside the display, and by `smelter/pdf` for an anchored text, another's and the Smelter's own.*
- **An archived resource is not indexed, whichever event names it.** One
  given new content while it is archived has no point until it is
  unarchived, which is what a start leaves too, and no text is derived for it
  until then.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **`yield:cloned` indexes the copy,** as `yield:created` indexes a resource
  that was made: a copy is a resource of its own, with bytes of its own, and
  where its text has to be derived it has none until one is added.
  *Held by `smelter/follow/tests/smelter.rs`.*
- **Nothing else in such an event's payload changes what is indexed.**
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/follow/tests/properties.rs`.*
- **`mark:archived` takes the resource's points out of the index, and the
  points of every annotation on it.**
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **`mark:unarchived` indexes the resource, and then each annotation the
  Archivist answers for it,** so that an unarchived resource is found again
  without a restart. The annotations are indexed whatever the resource's
  indexing came to: where its bytes were declined, or could not be read, too.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **`mark:added` indexes the annotation the event carries, where its
  resource is not archived**
  ([Indexing an annotation](#indexing-an-annotation)). An annotation made on
  an archived resource has no point until the resource is unarchived, which
  is what a start leaves too.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **`mark:body-updated` rewrites the entity types on the annotation's point
  to those its body states now, and asks nothing of the embedding
  provider:** a body changes nothing an annotation quotes. What the body
  states is asked of the Archivist then, and nothing of it is read from the
  event. An annotation that has no point is left with none, and one the
  Archivist no longer answers is passed by.
  *Held by `images/packages/rust/vectors-drivers/tests/store_contract/mod.rs`, `smelter/follow/tests/smelter.rs`, `smelter/follow/tests/properties.rs` and `smelter/index`.*
- **`mark:removed` takes the annotation's point out.** Removing one that is
  not there changes nothing.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **`mark:entity-tag-added` and `mark:entity-tag-removed` rewrite the entity
  types on the resource's points to the resource's entity types as they now
  are, and ask nothing of the embedding provider.** A resource with no points
  is left with none: its entity types are written when it is next indexed.
  *Held by `images/packages/rust/vectors-drivers/tests/store_contract/mod.rs`, `smelter/follow/tests/smelter.rs` and `smelter/index`.*

### Indexing a resource

- **The resource's media type says where its text comes from**
  ([`definitions/tables/media_types/registry.ml`](../definitions/tables/media_types/registry.ml)):
  decoded from the bytes, derived ([The anchored text](#the-anchored-text)),
  or nowhere. A `text/` type the registry does not list is decoded.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **It knows the checksum of the bytes before it decides anything,** so that
  whatever it decides is said of those bytes. Where the text is decoded, or
  has to be derived, it reads the bytes and takes their checksum. Where the
  resource has an anchored text of them, their checksum is the one that text
  says it was read from, and they are not read.
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/index` and `smelter/pdf`.*
- **Decoded text is the text the protocol says those bytes are**
  ([W3C-SELECTORS.md](./W3C-SELECTORS.md#the-text-of-a-resource)), in every
  encoding that rule reads: a Smelter is not a reader that decodes fewer.
  *Held by `sdk/rust/sdk/tests/decode_cases.rs`, for the reader the Smelter decodes with, `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **The text is cut into chunks as
  [`definitions/tables/text/chunk_cases.ml`](../definitions/tables/text/chunk_cases.ml) states,** by
  the two numbers of its settings.
  *Held by `smelter/follow/tests/chunk_cases.rs` and `smelter/index`.*
- **Every chunk is embedded before any point is written.** A resource whose
  chunks could not all be embedded keeps the points it had.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **The resource's points are then replaced by the new ones, all of them.** A
  resource whose text grew shorter keeps no point of the longer text.
  *Held by `images/packages/rust/vectors-drivers/tests/store_contract/mod.rs`, `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **Each point carries the chunk's text and its place among the chunks, the
  checksum of the bytes and the media type they were read as, the resource's
  entity types, the checksum of the anchored text where the text is one, and a
  mark when the text was read from pixels,** as
  [`definitions/tables/vectors/payload_cases.ml`](../definitions/tables/vectors/payload_cases.ml) states.
  The media type is the one the Archivist answered the bytes with, or the
  display's in the resource's description where they are not read, as it is
  written, with whatever parameters it states.
  *Held by `images/packages/rust/vectors/tests/payload_cases.rs`, `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **Only a resource that has text has points.**
  *Held by `smelter/follow/tests/properties.rs`, `smelter/follow/tests/smelter.rs` and `smelter/index`.*

### Indexing an annotation

- **An annotation's point is the embedding of the text its target quotes,**
  with the annotation's id, its resource, its motivation, its entity types
  and that text, as
  [`definitions/tables/vectors/payload_cases.ml`](../definitions/tables/vectors/payload_cases.ml) states.
  *Held by `images/packages/rust/vectors/tests/payload_cases.rs`, `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **An annotation that quotes no text, or only white space, has no point.**
  *Held by `smelter/follow/tests/reconcile_cases.rs`, `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **An annotation's point outlives its resource's text.** An annotation that
  quotes text, on a resource of the catalog, has a point whether or not the
  resource has any: it is in the record, and it quotes what it quotes. A
  resource whose bytes are declined loses its own points and not its
  annotations', and a start leaves the same.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/follow/tests/reconcile_cases.rs`.*
- **An annotation on a resource whose text was read from pixels carries the
  same mark,** read from the resource's points and not worked out again.
  *Held by `smelter/follow/tests/smelter.rs`.*

### Order

- **The events of one resource are applied one at a time, in the order of
  its record.**
  *Held by `smelter/follow/tests/smelter.rs` and `images/packages/rust/service/tests/follow_cases.rs`.*
- **The `mark:added` events that follow one another in a run of a resource's
  events have one turn:** the texts they quote are embedded in one batch, and
  the Archivist is asked once whether the resource is archived. Nothing waits
  for more to arrive, and one that arrives once the turn has begun is taken
  in a run of its own. Where the turn fails, each of its events is logged.
  *Held by `smelter/follow/tests/smelter.rs`; that each event of a turn that fails is logged is held by no case.*
- **The events of different resources are applied in no fixed order,** and
  the index ends the same either way.
  *Held by `smelter/follow/tests/properties.rs` and `smelter/follow/tests/smelter.rs`.*
- **An event delivered again is dropped:** it is at or below its resource's
  cursor.
  *Held by `smelter/follow/tests/properties.rs` and `smelter/follow/tests/smelter.rs`.*
- **An event that fails is logged, and stops its resource's log where it
  is,** until the next sweep takes the log on from there. The events of
  other resources are applied, and its health says how many logs are stopped
  (`following`, [Health](#health)).
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/index` and `smelter/provider`.*
- **An event whose payload is not its event's is refused:** it is logged,
  taken as nothing and counted, and the resource's later events are applied.
  *Held by `smelter/follow/tests/smelter.rs`; that such an event is logged is held by no case.*
- **The work a start plans takes its turn among a resource's events as an
  event does.** So it never puts back what a later
  event changed. Taking out an annotation's point takes its turn among the
  events of the resource the point says the annotation is on.
  *Held by `smelter/follow/tests/properties.rs` and `smelter/follow/tests/smelter.rs`.*
- **No more PDFs are worked on at once than its document states**
  (`pdfsAtOnce`), whatever asks for them: an event or the work a start plans.
  A PDF's turn lasts from reading its bytes to writing its points. One whose
  anchored text is there already takes no turn, since its bytes are not read.
  Deriving a scanned document's text holds a page's pixels and an OCR process,
  so how many fit at once is a matter of the memory a Smelter is given: the
  launcher writes the number its knowledge base's environment states, and
  otherwise one for each 2 GB of the Smelter's container, and one however
  little it has. A PDF that waits for its turn holds none of its bytes:
  whether a resource is a PDF is asked of its description, and its bytes are
  read when the turn comes. Bytes that turn out to be a PDF's where the
  description said otherwise are let go of, and read again in a turn. Every
  other resource is indexed beside them.
  *Held by `smelter/follow/tests/smelter.rs`, and by `cli/internal/launcher/smelterdoc_test.go` for what the launcher writes.*

## What it decides

For each resource it is asked to index, a Smelter decides one of two things
and says so.

- **It signals every decision on `smelt:settled`:** the resource, the
  checksum of the bytes it read, and `indexed` or `skipped`. A reader waits
  on that signal to know the Smelter has done with bytes it just saw
  recorded.
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/follow/tests/properties.rs`, `smelter/index` and `smelter/pdf`.*
- **`indexed` is signalled once the points are written.**
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/index`.*
- **`skipped` is signalled once the index says so:** the resource's points
  are out of it, and what it remembers of the skip is in it. Whoever asks the
  index after the signal, or never hears the signal, learns of the skip
  there.
  *Held by `smelter/follow/tests/smelter.rs`.*
- **`skipped` carries its reason,** one of six: `no-extractor`, the media type
  has no text; `empty`, the text is nothing but white space; `no-text-layer`,
  `encrypted`, `corrupt` and `too-large`, the ways a PDF is declined ([A PDF's
  text](#a-pdfs-text)), as its anchored text says it was.
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/index` and `smelter/pdf`.*
- **A skipped resource has no points.** Points made from bytes it had before
  are taken out. The points of its annotations are kept.
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/index` and `smelter/pdf`.*
- **The index remembers a skip of a media type that has text:** the checksum
  of the bytes that gave none, the media type they were read as, the reason,
  and the checksum of the resource's anchored text where it has one: one that
  says it was declined, or one with no text in it. It is forgotten when the
  resource is indexed, when it is archived, and when a start takes it out. A
  skip of a media type that has no text is not remembered: the catalog says as
  much of the resource.
  *Held by `images/packages/rust/vectors-drivers/tests/store_contract/mod.rs`, `smelter/follow/tests/smelter.rs` and `smelter/follow/tests/properties.rs`.*
- **Every skip is logged as a warning, with the resource, the reason, the
  media type and the checksum,** in the words of `not-indexed` in
  [`definitions/tables/smelter/messages.ml`](../definitions/tables/smelter/messages.ml). A resource is never left out of the index
  without a line that says so.
  *Held by `smelter/follow/tests/messages.rs`, for its words, and `smelter/index`.*
- **Bytes it could not read are not a decision,** the resource's own or its
  anchored text's. Nothing is signalled, the resource's points are not
  changed, and the failure is logged, as `content-unread` in
  [`definitions/tables/smelter/messages.ml`](../definitions/tables/smelter/messages.ml).
  Whoever waits is left to the end of its own wait.
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/follow/tests/properties.rs` and `smelter/index`.*
- **A signal that cannot be sent does not undo what was indexed.**
  *Held by `smelter/follow/tests/smelter.rs`.*

## A PDF's text

A PDF's text is derived, and comes with where each run of it is on a page.
[`definitions/tables/smelter/extraction_cases.ml`](../definitions/tables/smelter/extraction_cases.ml)
states what each kind of document becomes.

- **A document with a text layer of its own is read from that layer,** run by
  run, each with its place on its page.
  *Held by `smelter/pdfium/tests/extraction_cases.rs` and `smelter/pdf`.*
- **A scanned document is read from its pixels:** each page's images are
  taken out and read by OCR, and each word is placed on the page by the place
  of the image it was read from. No case of the table has a fixture with a
  word in its pixels, so its cases hold only that a scan in which nothing can
  be read is declined; the scan it holds beside them, whose pixels are words,
  is read with the real engine.
  *Held by `smelter/extraction/tests/extraction.rs` and `smelter/extraction/tests/ocr_text.rs`, which play the engine, by `smelter/pdfium/tests/extraction_cases.rs`, which reads that scan with the real engine, and by `smelter/pdf`, which records it with the Smelter as it ships.*
- **A document with pages of each kind is read both ways,** and names the
  pages that could not be read.
  *Held by `smelter/pdfium/tests/extraction_cases.rs` and `smelter/extraction/tests/extraction.rs`.*
- **A page that is a grid of cells is written as rows,** each row's cells on
  one line, in their order.
  *Held by `smelter/pdfium/tests/extraction_cases.rs` and `smelter/extraction/tests/tables.rs`.*
- **A filled form's values are part of its text.**
  *Held by `smelter/pdfium/tests/extraction_cases.rs`.*
- **A document that cannot be parsed, or that is larger than 200 MB, is
  declined, by name,** and one too large is declined before anything parses
  it. A scanned document in which nothing can be read is declined as having
  no text layer.
  *Held by `smelter/pdfium/tests/extraction_cases.rs`, `smelter/extraction/tests/extraction.rs` and `smelter/pdf`.*
- **An encrypted document is declined, by name.** No fixture the table names is encrypted.
  *Held by `smelter/pdfium/tests/extraction_cases.rs`, on a document that is encrypted.*
- **The outcome says how the text was got** (its `method`), and text read by
  OCR is marked on every point made from it.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/pdf`.*

### The anchored text

Where the text of a resource's display is derived, the resource has at most
one anchored text: a representation of it, which says what content it was read
from, by whom and with what
([ARCHIVIST.md](./ARCHIVIST.md#the-http-surface)).

- **What is indexed is the anchored text readers take,** whoever added it and
  whatever it was read with: the one read from the bytes the display has now,
  as [`definitions/tables/text/anchored_text_cases.ml`](../definitions/tables/text/anchored_text_cases.ml)
  states. It is read by its own checksum, and unpacked as
  [`definitions/tables/text/unpack_cases.ml`](../definitions/tables/text/unpack_cases.ml)
  states.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/pdf`.*
- **A resource that has one is not read again,** and nothing is derived for
  it. One read with an older reader or engine is a text the resource has.
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/pdf` and `smelter/reconcile`.*
- **For a resource that has none, the Smelter derives one from the display's
  bytes and adds it, a decline as well as a text.** It adds it as anyone adds
  a file, at the gateway's `POST /resources/{id}/representations`, as its
  service account. Its `contentChecksum` is that of the bytes it read. One the
  resource has from bytes the display had before is no text of it, and is the
  one the new one takes the place of (`replaces`).
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/pdf`.*
- **Its `instrument` is what the text was read with:** the PDF reader, and the
  OCR engine where that read a page of it, each by its name and its version.
  The Smelter's own version is not said.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/pdf`.*
- **It is added before anything is indexed or signalled.** So the index holds
  no text that the record does not, and whoever hears that content was settled
  finds its text.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/pdf`.*
- **When the resource changed meanwhile, the Smelter begins again from its
  description, once.** It learns so when the bytes it reads are not the ones
  the description states, or when the text it adds is refused with `409`. It
  then indexes the text the resource has by now, or derives one from the bytes
  it has by now: a text somebody added while a scan was being read is taken,
  and not written over. When that happens a second time, the resource's bytes
  are ones it could not read ([What it decides](#what-it-decides)).
  *Held by `smelter/follow/tests/smelter.rs`.*
- **A text that cannot be added is a failure,** as chunks that cannot be
  embedded are: nothing is indexed or signalled, the resource keeps the points
  it had, and the event that asked for it stops its log until the next sweep
  ([Order](#order)).
  *Held by `smelter/follow/tests/smelter.rs`.*
- **An anchored text whose file cannot be read, or does not have the bytes the
  record says, is not derived again.** It may be a person's, and its file may
  come back with the next checkout. It is bytes the Smelter could not read.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/reconcile`.*
- **A resource whose text is its bytes decoded is given none,** nor is one
  that has no text.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/pdf`.*

## The index

- **The index is two collections of points,** one of resources' chunks and one
  of annotations, searched by cosine similarity, **and a third that is never
  searched,** which holds what is remembered of each skipped resource.
  [`definitions/tables/vectors/payload_cases.ml`](../definitions/tables/vectors/payload_cases.ml) states
  what a point of each holds, and what is indexed for a filter.
  *Held by `images/packages/rust/vectors/tests/payload_cases.rs`, and for the collections a Qdrant then has by `images/packages/rust/vectors-drivers/examples/qdrant_live.rs`.*
- **Each knowledge base's index is collections of its own.** A Smelter
  makes, writes, reads, lists, counts and makes again only the collections of
  the knowledge base its document names, each named by the SHA-256 of that
  knowledge base's DID, a hyphen and the collection's word, as
  [`definitions/tables/vectors/payload_cases.ml`](../definitions/tables/vectors/payload_cases.ml) states. So
  knowledge bases share one Qdrant, and none reads, purges or empties
  another's: a reconcile reads its own collections alone, and so purges
  nothing of another's, and an index made again is its own.
  *Held by `images/packages/rust/vectors-drivers/examples/qdrant_live.rs`, against a Qdrant, and `smelter/kb_index`.*
- **It presents its token on every request to the index,** in Qdrant's
  `api-key` header: the value of the variable its document's
  `vectors.tokenEnv` names. The token may do anything with any collection of
  its Qdrant: its claims are global manage, as
  [`definitions/tables/vectors/token_cases.ml`](../definitions/tables/vectors/token_cases.ml) states. Qdrant
  makes and deletes a collection for no token less, and a Smelter makes its
  knowledge base's collections, and makes them again whenever it makes its
  index anew. So it is not Qdrant that keeps a Smelter to its own knowledge
  base's collections: the rule above does.
  *Held by `images/packages/rust/vectors-drivers/examples/qdrant_live.rs`, against a Qdrant that asks for a token, and `smelter/kb_index`, for the token the suite hands the Smelter it starts.*
- **A collection that is searched is as wide as the embedding model's
  vectors,** which the Smelter learns by asking the provider to embed once,
  each time it makes the collections: where there are none when it connects,
  and when it makes the index again. A Smelter that starts on an index that
  is there, and was made as it makes one, asks nothing.
  *Held by `images/packages/rust/vectors-drivers/examples/qdrant_live.rs`, against a Qdrant.*
- **The index states what made it:** the embedding provider's type and its
  model, and the two numbers a text is cut by. Where the model is served is
  no part of it. The two collections that are searched each state it, and an
  index whose two state different things states nothing.
  *Held by `smelter/follow/tests/index_stamp.rs` and `images/packages/rust/vectors-drivers/tests/store_contract/mod.rs`, and for a Qdrant by `images/packages/rust/vectors-drivers/examples/qdrant_live.rs`; that an index whose two collections state different things states nothing is held by no case.*
- **What a search of the index answers is what
  [`definitions/tables/vectors/store_cases.ml`](../definitions/tables/vectors/store_cases.ml) states.**
  *Held by `images/packages/rust/vectors-drivers/tests/store_contract/mod.rs`, for the in-memory store and for a Qdrant.*

## The embedding provider

A Smelter asks one provider for its vectors: an Ollama
(`POST <address>/api/embed`, with the model and a list of texts), or Voyage
(`POST https://api.voyageai.com/v1/embeddings`, with a bearer key).
[`definitions/tables/embedding/requests.ml`](../definitions/tables/embedding/requests.ml) states the numbers
below: how many texts a request carries and how many requests are made at
once, of each kind of provider; each request's time; when a busy provider is
asked again; and how many times a start asks again.

- **Every text a Smelter has embedded is a text that is searched, and it
  says so where the provider asks.** Voyage is told `input_type: document`;
  whoever searches the index tells it `query`. An Ollama is told neither: its
  API has no such member.
  *Held by `images/packages/rust/vectors-drivers/tests/providers.rs`.*

- **A batch of texts is cut into slices of 128, each one request, made in
  the order of the texts,** and the vectors are given back in that order.
  *Held by `images/packages/rust/vectors-drivers/tests/providers.rs` and `smelter/provider`.*
- **Each request has 15 seconds of its own,** counted from when it is sent
  and not from when its batch began. Asking a busy provider again is within
  them.
  *Held by `images/packages/rust/vectors-drivers/tests/providers.rs`.*
- **One request at a time is made of an Ollama, and four of Voyage,** however
  many resources are being indexed.
  *Held by `images/packages/rust/vectors-drivers/tests/providers.rs` and `smelter/provider`.*
- **A request for the vectors of documents that a provider answers 429 or
  503 is asked again,** after 1, 2 and 4 seconds, while the request's own 15
  seconds allow the wait. A provider that says it is busy four times fails
  the request with that status. A query is asked once: whoever searches is
  waiting.
  *Held by `images/packages/rust/vectors-drivers/tests/providers.rs` and `smelter/provider`.*
- **A request that fails fails its whole batch, and says which provider,
  which model, what status and which slice,** as `event-failed` in
  [`definitions/tables/smelter/messages.ml`](../definitions/tables/smelter/messages.ml) where it was an
  event's. The resource it was for gets no
  points from that attempt.
  *Held by `images/packages/rust/vectors-drivers/tests/providers.rs` and `smelter/provider`.*
- **A provider that answers 404 when the Smelter starts is taken to be still
  fetching the model, and one that cannot be reached to be still starting:
  either is asked again,** up to twelve times, within the time the Smelter
  has to start ([Boot](#boot)). No other failing status is waited on by a
  start, and the request that measures the model's vectors is asked once.
  *Held by `smelter/boot` for a 404, and by `images/packages/rust/vectors/tests/dimensions.rs` for both.*

## Boot

A Smelter starts in this order: it reads its settings; signs in; asks the
knowledge base which it is, on a stream that names no event; reaches its
embedding provider and its vector database; holds the index to what it makes
one by, and forgets its cursors where it made the index again; opens its
stream, which names every event of the record, and follows the record; opens its health port. Once it follows the record and
its stream is open, it sweeps the record, and a resource no cursor names is
started by a reconcile.

- **It serves the knowledge base its settings name, and no other.** Before it
  reaches its vector database it asks the knowledge base which it is
  (`browse:kb-requested`, which the Archivist answers from the committed
  `.xynolog/config.yaml`), and asks again while nothing answers there
  (`bus.peer-unavailable`), as it asks again for a page of the catalog. It
  asks on a stream of its own, which names that request's replies and no
  event of the record, and closes it before it reaches its vector database.
  Where the answer names
  another domain than its settings do, it refuses to start, naming both
  knowledge bases by their DIDs; where it is a failure, it refuses to start
  saying what failed. Either way it exits with a status other than 0 having
  made, read and emptied no collection: its token may make any
  ([The index](#the-index)), and the collections it would reach are those of
  the knowledge base its settings name. Told to stop while it asks, it exits
  with status 0.
  *Held by `images/packages/rust/service/tests/knowledge_base.rs`, `smelter/tests/boot.rs`, for the stream it asks on, the order and its being told to stop while it asks, and `smelter/kb_index`.*
- **A knowledge base that answers with the domain its settings name is
  confirmed, and it says so in its log,** as
  [`definitions/tables/service_telemetry/messages.ml`](../definitions/tables/service_telemetry/messages.ml)
  states `confirmed`: with that domain, and the DID the knowledge base names
  its agent by. *Held by no case.*
- **It gives up when the embedding provider or the vector database does not
  answer within a minute,** and exits with a status other than 0.
  *Held by `images/packages/rust/service/tests/connect.rs`.*
- **An index that states another model or another cut than the Smelter is
  configured with, or states nothing, is made again:** emptied, and as wide
  as the provider's vectors are then, before anything is followed. A warning
  in the log says what the index stated and what the Smelter makes one by,
  its [health](#health) says that this start made the index again, it
  forgets its cursors, and so every resource is started by a reconcile,
  which indexes every resource and every annotation again. An index that holds
  nothing and states nothing is given its stamp with no warning. The stamp
  says what made the vectors, and nothing of whether the index holds what the
  record holds now: the record and the index's collections are kept apart, one
  may be restored or cleared without the other, and no stamp says so. That is
  the reconcile's to find.
  *Held by `smelter/follow/tests/index_stamp.rs` and `smelter/reconcile`; the warning, and its absence where an index holds nothing and states nothing, are held by no case.*
- **Its health answers while a start's reconcile runs,** and events recorded
  from then on are applied as they arrive.
  *Held by `smelter/boot`.*
- **A reconcile that fails does not end the Smelter.** The failure is logged
  and reported in its [health](#health), the Smelter goes on applying what
  arrives, and the start is begun again, a second later and then twice as
  long each time, up to a minute.
  *Held by `smelter/follow/tests/smelter.rs`; that the failure is logged is held by no case.*

## Reconcile

Reconcile is how a Smelter starts the resources it has no cursor for: it finds
what the index has lost, or never held. It compares two things: what the index
holds, and what the catalog says the knowledge base holds, each resource's
anchored text with it. What its stream missed within a life it never needs to
find: the record has it, and the Smelter reads it there ([What it
follows](#what-it-follows)).
[`definitions/tables/smelter/reconcile_cases.ml`](../definitions/tables/smelter/reconcile_cases.ml) states
the work it plans for each difference, and is the rule; this section says it
in prose.

- **It runs when the Smelter starts with a resource no cursor names:** after
  every `xynolog start`, whose container keeps no cursor, and after an index
  was made anew. A Smelter started again with its cursors takes what was
  recorded since, and runs none. A reconcile asked for while another runs
  waits for it.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/reconcile`.*
- **It reads the index before it reads the catalog,** so that a resource
  indexed while it runs is never taken for one that should not be there.
  *Held by `smelter/follow/tests/smelter.rs`.*
- **A resource of the catalog whose media type has text, and which has no
  points, is indexed,** unless the index remembers skipping it, by the
  checksum and the media type the catalog states of it, and by the anchored
  text it has where its text is derived: its bytes gave no text, and they are
  the bytes it has. A catalog that states no checksum does
  not say so, and such a resource is indexed.
  *Held by `smelter/follow/tests/reconcile_cases.rs`, `smelter/follow/tests/smelter.rs` and `smelter/reconcile`.*
- **One whose points carry another checksum than the catalog states is
  indexed again.**
  *Held by `smelter/follow/tests/reconcile_cases.rs` and `smelter/reconcile`.*
- **One whose points carry another media type than the catalog states, or
  none, is indexed again:** the same bytes read as another type are another
  text. A media type is compared as it is written.
  *Held by `smelter/follow/tests/reconcile_cases.rs` and `smelter/follow/tests/smelter.rs`.*
- **One whose points carry the catalog's checksum and other entity types has
  its entity types rewritten, and nothing is embedded.**
  *Held by `smelter/follow/tests/reconcile_cases.rs` and `smelter/reconcile`.*
- **One whose text is derived, and whose points were not cut from the anchored
  text it has, is indexed again, from that text.** So is one the index
  remembers skipping by another. A text somebody added while the Smelter was
  not running is found so.
  *Held by `smelter/follow/tests/reconcile_cases.rs` and `smelter/reconcile`.*
- **One whose text is derived, and which has no anchored text of the bytes it
  has, is indexed whatever the index holds of it.** Its text is derived and
  added as it is, a decline too. So a knowledge base whose files came without
  their anchored texts is given them at a start.
  *Held by `smelter/follow/tests/reconcile_cases.rs`, `smelter/follow/tests/smelter.rs` and `smelter/reconcile`.*
- **Points of a resource that is none of the catalog's resources with text
  are taken out, and so is what is remembered of its skip:** one that is
  archived, one that is gone, one whose media type has no text.
  *Held by `smelter/follow/tests/reconcile_cases.rs` and `smelter/reconcile`.*
- **An annotation that quotes text, on any resource of the catalog, and has
  no point is indexed; a point whose annotation is not among them is taken
  out.**
  *Held by `smelter/follow/tests/reconcile_cases.rs` and `smelter/reconcile`.*
- **A point that carries other entity types than its annotation's body
  states has them rewritten, and nothing is embedded.** They are compared in
  no order.
  *Held by `smelter/follow/tests/reconcile_cases.rs`, `smelter/follow/tests/smelter.rs` and `smelter/reconcile`.*
- **Where it plans to index a resource and an annotation on it, the resource
  comes first,** since an annotation's point takes its mark of text read from
  pixels from the resource's points as they then are. The rest of the work is
  in no stated order.
  *Held by `smelter/follow/tests/reconcile_cases.rs` and `smelter/reconcile`.*
- **The work is done at most eight items at a time,** each in its turn among
  its resource's events ([Order](#order)), and no more PDFs among them than
  its document states. *Held by `smelter/follow/tests/smelter.rs`.*
- **Work planned for a resource that an event has arrived for since the
  reconcile began to read is looked at again when its turn comes.** It asks
  the Archivist what the record holds then, and does what that wants. A
  resource archived since is not indexed, and neither are the annotations on
  it; an annotation removed since is not indexed; and points that were to be
  taken out are kept where the catalog has their resource, or their
  annotation, again. Work that is no longer wanted is not done, is counted
  nowhere, and a line of the log says so. Work planned for a resource no
  event has arrived for is done as it was planned.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/follow/tests/properties.rs`; the line of the log is held by no case.*
- **An index that was cleared is filled again whole** by this pass, when the
  Smelter next starts. The anchored texts are in the record, so no document is
  read again for it.
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/follow/tests/properties.rs` and `smelter/reconcile`.*
- **It reports** what the resources it set out to index came to: how many
  were indexed (`resourcesEmbedded`), skipped, by reason
  (`resourcesSkipped`), unread (`resourcesUnavailable`), and failed
  (`resourcesFailed`); how many it planned to rewrite the entity types of
  (`resourcesRestamped`) and to take out (`resourceVectorsDeleted`); how many
  annotations it planned to index (`annotationsEmbedded`), to rewrite
  the entity types of (`annotationsRestamped`) and to take out
  (`annotationVectorsDeleted`); and how many resources of the catalog have
  text (`resourcesEligible`) and how many have points when it ends
  (`resourcesIndexed`). The first four add up to how many resources it set
  out to index, less any whose indexing was no longer wanted when its turn
  came.
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/follow/tests/reconcile_cases.rs`, `smelter/boot` and `smelter/reconcile`.*

## Health

The answer is a [`SmelterHealth`](../definitions/schemas/smelter/smelter_health.ml).

A Smelter's health answers for the Smelter alone, and from what it holds: to
answer, it asks nothing of the gateway, of its embedding provider or of its
vector database. Whether each of those is up is its own to say, and whoever
runs the stack watches each for that. What only the Smelter knows is here:
which knowledge base it serves, whether events reach it, how far it has followed the record, how its
reconcile ended, and what its index is made by. Its index is as the record
says, as far as the Smelter knows, when `stream` is `open`; `following` says
the sweep is `done` and no log is stopped; and `reconcile` is `done`, with
nothing failed and nothing unavailable in its summary, or `pending`, where
every resource had a cursor at its start.

- **`GET /health`, on the port its document states, answers `200` with a JSON
  object of seven members:** `status`, `kb`, `stream`, `following`,
  `eventsProcessed`, `reconcile` and `index`.
  *Held by `smelter/boot`.*
- **`status` is `ok` whenever the Smelter answers.** It says that the process
  is up and answering, and nothing else: a Smelter whose stream is down, or
  whose reconcile failed, answers `ok`, and says what is so in the members
  beside it.
  *Held by `smelter/boot`, for a Smelter whose reconcile has ended and for one whose reconcile is at work.*
- **`kb` is the DID of the knowledge base it serves:** the one its settings
  name, which that knowledge base said it is before the Smelter reached its
  index ([Boot](#boot)).
  *Held by `smelter/boot`.*
- **`stream` is the state of the Smelter's own stream of the record,** one of
  the seven of
  [TRANSPORT-HTTP.md § Connection lifecycle](./TRANSPORT-HTTP.md#connection-lifecycle).
  Events are delivered to it while it is `open`. It is the Smelter's stream,
  and no report on the gateway: a Smelter whose token was refused is
  `unauthenticated` at a gateway that serves everyone else.
  *Held by `smelter/boot`, for a stream that is open.*
- **`following` is how far it has followed the record,** as every follower
  of the record says it: `sweep`, the latest sweep's phase (`pending` before
  its stream first opens, `running`, `done`, or `due` where the record could
  not be listed, or its start's reconcile failed, and the sweep is tried
  again); `stopped`, how many resources' logs a failed taking has stopped
  until the next sweep; `refused`, how many events it refused as recorded;
  and `streamDrops`, how many times its stream has dropped since it started,
  each logged as a warning. What is recorded while the stream is down is not
  delivered when it opens again: the stream names no scope, and the gateway
  gives a stream what it missed for a scope alone
  ([TRANSPORT-HTTP.md § Event id and resumption](./TRANSPORT-HTTP.md#event-id-and-resumption)).
  The sweep at the reopening takes it from the record.
  *Held by `smelter/follow/tests/smelter.rs` and `smelter/boot`; that each drop is logged as a warning is held by no case.*
- **`eventsProcessed` is the number of events it has applied since it
  started:** events of the kinds that do something
  ([`definitions/tables/smelter/applied.ml`](../definitions/tables/smelter/applied.ml)), and not refused.
  An event taken as nothing is not counted.
  *Held by `smelter/follow/tests/smelter.rs`, and by `smelter/boot` for a Smelter that was delivered nothing.*
- **The work of reconcile is not counted among the events processed.**
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/boot` and `smelter/reconcile`.*
- **`reconcile` is how far the latest reconcile has got:** a `phase`
  (`pending`, `running`, `done` or `failed`), with the pass's `summary` when
  it is done (a [`SmelterReconcileSummary`](../definitions/schemas/smelter/smelter_reconcile_summary.ml)), or its `error` when it failed.
  *Held by `smelter/follow/tests/smelter.rs`, `smelter/boot` and `smelter/reconcile`.*
- **`index` is what the Smelter holds its index to, and what this start did
  for that:** `stamp`, the model and the cut it makes an index by
  ([Boot](#boot)); and `madeAnew`, whether this start made the index again,
  as it does where the index stated another stamp, or none.
  *Held by `smelter/boot` and `smelter/reconcile`.*

## Stopping

- **On SIGTERM a Smelter stops applying, closes what it holds open, writes its
  cursors, and exits with status 0.** *Held by `smelter/boot`.*

## Telemetry

- **A Smelter started with `OTEL_EXPORTER_OTLP_ENDPOINT` exports, as
  `xynolog-smelter`, exactly what
  [`definitions/tables/service_telemetry/telemetry.ml`](../definitions/tables/service_telemetry/telemetry.ml)
  lists for the smelter, and the rows of
  [`definitions/tables/sdk_telemetry/telemetry.ml`](../definitions/tables/sdk_telemetry/telemetry.ml)
  the first names for it under `sdk`.** Those are what every service says of
  its own process (when it started, how late its loop runs, its memory), how
  many points its index holds, a span for each frame it sends and each it
  receives on the bus, and a count of the frames it sent. Every span and
  metric it exports is one of those rows, of the row's kind, carrying only
  the row's attributes; and every one of those rows that its work can make
  arrives, with every attribute the row does not mark as conditional. All of
  it is exported under the resource the table's `resource` rows list for the
  smelter: its name, its version, and `xynolog.kb`, the DID of the knowledge
  base its document's `kb` names.
  *Held by `smelter/telemetry`.*
- **`xynolog.vector.index.size` is the number of points its index holds,** of
  resources and of annotations together. A Smelter that exports asks its
  index for the number when it has started, and again once in each export
  interval, and the gauge says what was last answered. While the index does
  not answer, each asking that failed is logged as a warning and the gauge
  says nothing: a number answered before says nothing of now.
  *Held by `smelter/telemetry` and `smelter/follow/tests/telemetry.rs`; that each asking that failed is logged as a warning is held by no case.*
- **An event it logs while a span is current carries that span's trace and
  its own id** (`trace_id` and `span_id`), in either form of its log. One
  logged in no span carries neither.
  *Held by no case.*

## Environment

[`definitions/tables/service_environment/variables.ml`](../definitions/tables/service_environment/variables.ml) lists these for the Smelter, but the variables its document names.

A Smelter's own code reads these from its environment, beside its document,
and no others:

| Variable | What it is |
|---|---|
| `XYNOLOG_OIDC_CLIENT_ID`, `XYNOLOG_OIDC_CLIENT_SECRET` | Its service account at the knowledge base's issuer. Required |
| the variables its document names | Its token for the vector index, required. A stack the launcher starts names `QDRANT_TOKEN` for it where the launcher runs the Qdrant, and gives it a token the launcher mints. Its embedding provider's key, for a provider that takes one, and required then. An Ollama takes none |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | The OTLP/HTTP collector its spans and metrics are exported to ([Telemetry](#telemetry)). Without it, and without the console exporter, it exports nothing and writes no span or metric anywhere |
| `OTEL_SERVICE_NAME` | The `service.name` its spans and metrics carry; `xynolog-smelter` when unset or empty |
| `OTEL_SDK_DISABLED` | Set to `true`, it exports nothing, whatever else is set |
| `OTEL_CONSOLE_EXPORTER` | Set to `true`, with no endpoint, it writes spans and metrics to its output instead of exporting them |
| `OTEL_METRICS_EXPORTER` | Set to `console`, it writes metrics to its output, while spans still go to the endpoint |
| `OTEL_METRIC_EXPORT_INTERVAL` | The milliseconds between metric exports; 30000 when unset |
| `SUPERVISE_EVENTS`, `SUPERVISE_NAME` | The supervisor's events log, one `starting <name>` line for each life of the process, and that name. With both, it reports `xynolog.process.restarts`: the lives the log records, less one. Without either, the metric does not exist |

The libraries it is built on read some unasked. Its OpenTelemetry SDK and
exporter read the standard variables they read on their own, such as how long
a finished span waits to be exported (`OTEL_BSP_SCHEDULE_DELAY`), but none
that would say where its telemetry goes or the name it goes under. Xynolog's
SDK reads `XYNOLOG_BUS_LOG`, and with any value that is not empty writes a
line to the service's output for each frame it sends and receives. It runs
the `tesseract` program, which finds its own language data.

What each telemetry variable does is what the Worker service's does
([WORKER-SERVICE.md](./WORKER-SERVICE.md#environment)).
*Held by `smelter/environment`.*

*Held by `smelter/boot`, `smelter/telemetry` and `smelter/environment`; that it reads no others is held by no case.*

## Not specified here

- **What a Smelter itself changes.** The index states the model and the cut.
  A change to how a Smelter makes a point that is neither of those (where it
  cuts at a boundary, what it tells its provider a text is for, how it
  derives a document's text) is in no stamp, and an index made before such a
  change is not made again. Nor is an anchored text: its `instrument` says
  what it was read with, and one read with something older is kept.
- **Events it does not follow.** `yield:moved` and
  `yield:representation-removed` change a resource, and the index is not
  told of either as it happens.
- **What reconcile's counts mean when work fails.** The four counts of what
  the resources it set out to index came to are outcomes. The other counts
  are of what was planned.
- **Telemetry of its own work.** No span or metric says what a Smelter
  indexed, skipped or failed on: its log and its health say that.
