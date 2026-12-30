# Archivist conformance suite

A black-box suite for the Archivist. It starts Archivist processes and meets
them only where the rest of Xynolog does: on the bus, through a real gateway;
at their HTTP surface, as a service; and in the files they keep, which other
processes read. It checks what they do against
[contract/ARCHIVIST.md](../../../contract/ARCHIVIST.md), the schemas `specs/`
gives every channel and every file, and the Archivist's
[API](../../../definitions/archivist/openapi.ml).

The suite imports nothing from an Archivist. What names one is `archivist` in
the run's [implementations file](../../README.md#implementation-manifest).
Xynolog's names the Rust Archivist's binary, built in the consumer
repository.

## The world around an Archivist

Each file runs its cases in a world of its own
([harness/archivist_world.ml](../harness/archivist_world.ml)):

- a knowledge base's working tree, made fresh, with its committed
  project file, and a git checkout unless the file is about one
  that is not;
- a state volume beside it;
- the trusted issuer ([harness/issuer.ml](../harness/issuer.ml)), which
  grants the Archivist's service account;
- a gateway on the in-process plane, the Archivist's only route to the bus;
- the Archivist ([harness/archivist.ml](../harness/archivist.ml)), started
  with `--config` and an
  [`ArchivistConfig`](../../../definitions/schemas/archivist/archivist_config.ml)
  document held to its schema. The harness refuses to start it with an
  environment variable that
  [`definitions/tables/service_environment/variables.ml`](../../../definitions/tables/service_environment/variables.ml)
  does not list for it.

Cases play people, workers and sidecars. They emit through the gateway and
read replies and facts off their own streams, call the HTTP surface with a
service account's token, and read the log, the views, the projections, the
index and the git index straight off the disk, each where
[`definitions/tables/archivist/layout.ml`](../../../definitions/tables/archivist/layout.ml) or
[`definitions/tables/archivist/derived.ml`](../../../definitions/tables/archivist/derived.ml) files it.
Every frame a stream carries must be what the registry says its channel
carries; every response what the Archivist's API declares; every file what
its schema says; and a case fails otherwise, whatever it was about.

Every text a case holds is Protocol's: the Archivist's refusals, its HTTP
errors, the lines it logs and the words it refuses a boot in from
[`definitions/tables/archivist/messages.ml`](../../../definitions/tables/archivist/messages.ml), the
refusals to start from
[`definitions/tables/service_environment/boot_refusals.ml`](../../../definitions/tables/service_environment/boot_refusals.ml)
and a refused document's fault from
[`definitions/tables/client/fault_words.ml`](../../../definitions/tables/client/fault_words.ml),
and the vocabulary a knowledge base is seeded with, in its order, from
[`definitions/tables/archivist/default_entity_types.ml`](../../../definitions/tables/archivist/default_entity_types.ml).

## What it checks

- **Boot** ([`boot.ml`](boot.ml)): the health answer, every refusal to
  start, in the table's words and its line: the document unnamed,
  unreadable, not JSON, or refused by its schema; no service account; no
  project file, so no `site.domain`; a knowledge base that syncs git and is
  not a checkout; an event file where no stream is, refused before anything
  is asked or written, as other files in the knowledge base's folder are not;
  a gateway that serves another knowledge base than the tree, refused naming
  both, with nothing of the tree touched. And a clean stop.
- **Resources** ([`resources.ml`](resources.ml)): an upload stored, recorded
  and published; the line in the log, the view, the index entry, where each
  is filed; the descriptor `browse:resource` answers, with the sequence
  number of the resource's last event; the content and the description over
  HTTP, and who is admitted to them and to the event log; each range of the
  content
  ([`byte_range.ml`](../harness/byte_range.ml)), of a file somebody has since
  changed, and of one of 1 TiB, from which only the range is read; every
  upload refused, one without an `Idempotency-Key` among them; every upload,
  and every `yield` command that names a file, refused a place that is hidden,
  outside the working tree or named with no `file://`, with what is there left
  as it was; a media type that no `Content-Type` carries, as one with a line
  break in it, refused of an upload and of every `yield` command that states one,
  with nothing recorded;
  new content, and none for a resource not held; archive and unarchive, entity
  types; every file left as it is by an archive or an unarchive that names one;
  the address a resource came from, which new content leaves; a resource
  attributed to whoever sent it, whoever they say it is by; and the order
  facts are published in, to a resource's scope and to none.
- **Which representation is answered** ([`choice.ml`](choice.ml)): each read of
  [`definitions/tables/archivist/accept_cases.ml`](../../../definitions/tables/archivist/accept_cases.ml),
  of a resource that holds what the case does, its description among the
  answers; an anchored text once there is
  one of the resource's present content, and a 406 until then; the one a
  checksum names, whatever the `Accept`; and a range of the one its `Accept`
  prefers.
- **Representations** ([`representations.ml`](representations.ml)): a file
  added to a resource beside its display, stored, recorded, indexed and
  published; bytes the resource holds answered with the representation that
  holds them, added again, twice at once and stated otherwise; a place that is
  one place however its URI spells it, in the working tree, the index, a
  directory's listing and `yield:update`, which refuses it by another name;
  one place by two names, through a link to a directory, and staged by the
  directory's own; names that differ in case or in how an accent is written,
  which are one place only where the disk says so: on one that keeps case
  apart, as CI's does, the case holds that they are two; a link to a file,
  symbolic or hard, which is a place of its own; two files sent to one place
  at once; every file refused, for its role, its media type or its place among
  them, by whatever URI the place is named, one that cannot be stored, and one
  whose place somebody's file takes while it is stored; the same of a new
  resource's display and of a copy's, which replaces nothing, at a place a
  resource holds, its file there, gone or archived, or where a file is that
  the record does not hold, an empty one among them, and of the commands that
  make a resource of a file that is there, two of different kinds sent at once
  among them; a copy so refused, which leaves its source as it was and its
  token good; what the record refuses, refused before its file is stored; an
  upload sent again under its key, which is not refused for its display's
  place; each file read by its checksum, and none by that of content it no
  longer has; the display told by its role and not by where it is in the list,
  and nothing read in place of one that is not there; new content that is the
  display's alone; an upload that brings a resource with its further files,
  recorded whole, completed when sent again, and refused whole, for two files
  that go to one place by two names among the rest, and for a file somebody
  put at one of its places while it was stored; what somebody saves over the
  files of one that is refused, its display's among them, which stays; while
  one is being refused, another upload that brings one of its files by another
  name, which keeps the file, and a `yield:create` of it, which records
  nothing; what is being stored when such an upload arrives, which it waits
  for, and each way a file comes into the record after it, which waits for it,
  wherever the files go; one sent again for files its resource lacks, which an
  addition elsewhere waits for, and which takes out the files it stored when a
  later one cannot be; uploads stored and recorded though their caller goes
  away, and though the Archivist is told to stop then; and what `yield:moved`,
  `yield:representation-added` and `yield:representation-removed` written into
  a log by hand change in the view and the storage-uri index.
- **The vocabulary's commands** ([`vocabulary.ml`](vocabulary.ml)): an entity
  type and a tag schema recorded when they change the vocabulary, and neither
  recorded nor published when it has them already, whoever sends them, one
  schema with its members in another order among them; the answer that says
  which; and what two send at once, recorded once.
- **What an act was done with** ([`instrument.ml`](instrument.ml)): what a
  sender says they did it with, recorded on each event the act appends, for
  every command
  [`definitions/tables/bus/registry.ml`](../../../definitions/tables/bus/registry.ml)
  lets say it, and for an upload, its further files and a file added; shown
  by the resource, the representation and the annotation the act made,
  whatever is done to them after, by a view built again from the log, and by
  each event of the history a reply gives; and refused of an upload, naming
  the setting refused and never its value, a credential's name among them.
- **An upload sent again** ([`idempotency.ml`](idempotency.ml)): one carrying
  an `Idempotency-Key` its principal has used makes no new resource. With the
  same fields and bytes of the display it is answered with the resource the
  key made, sent again, sent twice at once, carrying a clone token already
  spent, saying what it was made with in another spelling, and after a
  restart; with other bytes or other fields, or said to be made with
  something else, or with something where nothing was said, it is refused 422,
  and nothing is stored or recorded; as a worker's that cites no job it is
  refused as a first upload is, whatever else differs. Another principal's key
  of the same text is another key.
- **Annotations** ([`annotations.ml`](annotations.ml)): an annotation
  assembled, a batch committed once however often it is sent, an annotation
  refused that says who made it or what with, bodies changed,
  a reference bound again holding the later link alone and none once it is
  removed, an annotation with no `body` once the last item of it is removed, in
  the view, over HTTP, read alone, in the published fact and after a restart, an annotation removed, what each reads back as, a resource's
  annotations over HTTP, the annotation a published fact carries, a span of
  a recording's time marked, recorded and listed as it was sent, and a
  generated resource linked from the annotation it was generated for by the
  time its creation is answered, on `yield:create` and over HTTP. One is
  taken on each media type
  [`definitions/tables/media_types/registry.ml`](../../../definitions/tables/media_types/registry.ml)
  has an anchoring for, and refused on every other.
- **A resource's anchored text** ([`anchored_text.ml`](anchored_text.ml)):
  one is added as a representation, at the place the Archivist chooses, and
  says what it was read from, who added it and with what; each file of
  `text/unpack-cases` is taken or refused as its case says; a newer one is
  written over the one it names, and both are in the log; its file is beside its
  resource's events, whose stream is listed, read and gone on from without it,
  before a restart and after one; one sent again
  records nothing and puts its file right; the same bytes are recorded again
  when anything else of them is new; one of a content the display had before is
  recorded as that content's, and shown once the content is back; what is shown
  is what the log says, though a display or a text was taken out of it by hand;
  and one is refused when its content has another than the one it names, for
  content the display never had, for a display with none, and at a place its
  sender names.
- **Browse** ([`browse.ml`](browse.ml)): the knowledge base, the vocabulary
  and its seeding, tag schemas, the listing, a resource's events, persons
  named by their profile, the principals asked after and everybody, a
  directory of the working tree, an answer larger than the largest bus
  message answered as a failure at once, and the engines.
- **Clone tokens** ([`clone.ml`](clone.ml)): issued, looked up, spent on a
  copy over the bus and by an upload, the copy showing what it was made with
  and not what its source was, carrying no address it came from, and refused; and
  no token for content that cannot be looked at, which is not said to be gone.
- **Jobs** ([`jobs.ml`](jobs.ml)): the lifecycle recorded in a resource's
  stream, no completion recorded of another verb than the stream records
  for its job, or of another thing than it records the job to yield, a member no schema names left out of what is recorded, what
  somebody deleted since a job was first assigned not brought back by that
  job's commits, a worker's writes attributed to whoever the job was assigned
  for, with the worker as who made them, whatever it says of itself in an
  upload, an anchored text added to a resource for the job that yields it or
  the job that made the resource, and every refusal of a write that cites no
  job or the wrong one, or whose annotation names who made it.
- **Conversations** ([`conversations.ml`](conversations.ml)): a message, a
  tool call and an answer recorded as they happen, each text a resource at its
  place, with the id
  [`definitions/tables/archivist/conversation_file_cases.ml`](../../../definitions/tables/archivist/conversation_file_cases.ml)
  gives it; two turns after one, and two that come after none; a turn that is
  a resource already there; one text given to a model in two conversations,
  which is one resource; every message that does not follow from what the
  conversation holds, refused with nothing recorded; a message whose media
  type no `Content-Type` carries, refused the same; a message and a given text
  stored over whatever is at their places, an empty file and one cut short
  among them; a conversation's id refused for a capital, or as a name Windows
  keeps for itself; a message sent again, twice at once, with its file changed
  by hand and after a crash between its resource and its turn, recorded once,
  and another under its ids refused; a call sent again with a number in it
  written otherwise; new content refused to a message and to a given text;
  what a resource was made as, which no upload, command or copy says; a
  conversation, a run and the list as their streams add up to them, before a
  restart and after one; the resources listed without those made for
  conversations, and those alone; and a conversation's stream followed by
  position, published once for each event, and staged with its messages.
- **What is accepted** ([`accepts.ml`](accepts.ml)): one started on the
  conversations and the resources of
  [`definitions/tables/archivist/ask_cases.ml`](../../../definitions/tables/archivist/ask_cases.ml)
  and on the conversations of
  [`definitions/tables/archivist/lean_ask_cases.ml`](../../../definitions/tables/archivist/lean_ask_cases.ml)
  is asked what each case asks, and records the events its case says and no
  other, or refuses it as its case says and records nothing.
- **The record read by position** ([`events.ml`](events.ml)): a stream's
  events from a sequence number on, a page at a time, across the files it is
  kept in, each answer with the sequence number of the stream's last event;
  the vocabulary's and a principal's read by their names as a resource's is;
  a name of no kind there is; and every stream that has an event listed by
  its name, with its last sequence number.
- **The record across restarts** ([`record.ml`](record.ml)): the sequence
  numbers of each kind of stream after a stop and after a crash, every view
  and projection rebuilt
  from the log, a wrong view corrected and an orphan reaped, the rebuild
  skipped when the document says so, a log read as it is found, a file it
  holds in a hidden place read and cloned but given no new content there,
  and clone tokens forgotten. A line of JSON without one of the members every
  event has is no event to any read of the log. An annotation that a log adds
  with an empty list has no `body`. A resource whose stream cannot be read at
  a start keeps its view and the places of its files. A view that cannot be
  read, cut short, something else or leading nowhere, is answered from the log, logged by
  its path and written again at the next event; and where the views cannot be
  listed, a list of resources, or of a folder's files, has every resource in it
  or is refused and logged. And a line cut short, between two letters or
  inside one, in a resource's stream or in the vocabulary's, or left as
  zeros: ended before the next event, by the process whose write failed and by
  one started since, skipped as no event, and every other event kept. And an
  event whose flush fails: the Archivist ends, having answered and published
  nothing. Each of these runs in a world of its own. A write is made to fail
  with a directory in the log file's place, since the suite cannot fill a
  disk, and a flush with a link to `/dev/null` there: the Archivist has to
  open the file for each append. The suite sees no other flush: neither that
  of a new file's name nor that of an upload's content.
- **The knowledge base's folder** ([`folder.ml`](folder.ml)): each file an
  Archivist leaves in it is of one kind of
  [`definitions/tables/archivist/layout.ml`](../../../definitions/tables/archivist/layout.ml)
  and of no other. One started on the knowledge base of
  [`definitions/tables/archivist/example_cases.ml`](../../../definitions/tables/archivist/example_cases.ml)
  makes the very files the example says, answers its conversations as it says,
  and leaves its folder as it was.
- **What each event changes** ([`event_rules.ml`](event_rules.ml)): one started on
  the streams of
  [`definitions/tables/archivist/event_rule_cases.ml`](../../../definitions/tables/archivist/event_rule_cases.ml)
  and of
  [`definitions/tables/archivist/lean_event_rule_cases.ml`](../../../definitions/tables/archivist/lean_event_rule_cases.ml)
  shows each resource, each vocabulary and each conversation as its case says,
  and answers no conversation whose last event does not fit those before it.
- **A tree written before** ([`fixture.ml`](fixture.ml)): the knowledge base
  in `fixtures/typescript-tree`, written by the Archivist's first
  implementation and kept as it was left, but for what `fixture.ml` says was
  changed, is rebuilt from its log into the very views it was left with, byte
  for byte, served as recorded, and gone on from.
- **Environment** ([`environment.ml`](environment.ml)): what each variable
  `definitions/tables/service_environment/variables.ml` lists for the
  Archivist changes, and that a reply continues its request's trace.
- **Telemetry** ([`observability.ml`](observability.ml)): the `bus.recv` and
  `bus.emit` spans its frames make, the depth of what is waiting to be
  published, each git command measured and a staging degradation counted,
  and, last, everything exported held, in both directions, to the rows of
  [`definitions/tables/service_telemetry/telemetry.ml`](../../../definitions/tables/service_telemetry/telemetry.ml)
  that list the Archivist and the rows of
  [`definitions/tables/sdk_telemetry/telemetry.ml`](../../../definitions/tables/sdk_telemetry/telemetry.ml)
  for the SDK transport it reaches the bus through, and to the table's
  `resource`: exported under exactly the keys it lists for the Archivist,
  with `xynolog.kb` the DID of the `site.domain` its tree commits.
- **Staging** ([`staging.ml`](staging.ml)): what reaches the git index and
  within what bound, each kind of stream among it, a new one by its log and not
  what else is in its directory, a file whose name git could
  take for a pattern staged alone, that an archive unstages nothing, the
  branch, a batch that cannot be staged, a path that git refuses, which costs no
  other of its batch its place and is named in the log, and a knowledge base that
  does not sync git, which runs none.

Behaviour ARCHIVIST.md lists as a known defect is not pinned by any case. A
case the Archivist this suite is held to is known to fail says why, and fails the run once it
passes.

## Running it

The implementation and its drivers are built in their owning repository and
named in an implementation manifest. This suite does not build consumer
code. `git` and `nats-server` must be on `PATH`, and the disk that has the
machine's temporary directory must make symbolic links and hard links. From the
repository's root:

```bash
dune build --root conformance/ocaml
```

```bash
./conformance/ocaml/_build/default/bin/main.exe archivist --implementations /absolute/path/to/implementations.json
```

The suite runs four workers unless `-j` says otherwise.
