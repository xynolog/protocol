# Weaver

What the Weaver does: the process a weaver image runs. It keeps a graph
database in step with the record. It follows the record as every follower of
it does ([TRANSPORT-CONTRACT.md § What repairs a passing frame](./TRANSPORT-CONTRACT.md#what-repairs-a-passing-frame)),
applies the events of each resource and each conversation to the graph, says how
far it has got, and,
once its first sweep of the record is done, repairs what the graph lost. What
the record is, and what the Archivist answers, is
[ARCHIVIST.md](./ARCHIVIST.md); what the bus carries is
[EVENT-BUS.md](./EVENT-BUS.md).

A Weaver written in another language does what is written here. If the code
deviates from it, the code is wrong, or this document is wrong and is
corrected deliberately. There is no third option.

**How this document is held.** Each rule ends with *Held by* and what fails
when a Weaver breaks it. `weaver/<case>` is the file `<case>.ml` of the
weaver conformance suite
([`conformance/ocaml/weaver`](../conformance/ocaml/weaver/README.md)),
which starts a Weaver as a process behind a real gateway and a real Archivist,
records through the Archivist, and reads the graph back from a real database:
the same cases judge every implementation. A path names a test. Some are
runners of a case table, which every implementation runs through its own code:
[`definitions/tables/weaver/fold_cases.ml`](../definitions/tables/weaver/fold_cases.ml),
[`definitions/tables/graph/codec_cases.ml`](../definitions/tables/graph/codec_cases.ml)
and
[`definitions/tables/graph/store_cases.ml`](../definitions/tables/graph/store_cases.ml).
The others are tests of Xynolog's own Weaver and of the crates it is built on.
A rule marked "Held by no case" is one nothing checks.

**The graph is a projection, and not a copy.** The record is the system of
record: everything in the graph can be made again from it. The graph holds
what the questions that cross documents need, and no more. An annotation's
attribution list and a comment's text are the views' to keep, and are not in
it. So whether the graph is right is never asked by comparing it with a view:
it is asked against what the graph is to hold of that view, which the codecs'
table states.

## Settings

A Weaver reads its settings from a configuration document, the protocol's
[`WeaverConfig`](../definitions/schemas/weaver/weaver_config.ml), at the
path its `--config` flag names. The document is resolved: every address in it
is literal, every credential is named by the variable that holds it, and the
Weaver defaults nothing it leaves out. It states the knowledge base it serves ([`KbIdentity`](../definitions/schemas/components/schemas/kb_identity.ml): its name and domain, which its telemetry names it by, and which the knowledge base at its gateway must say it is before the Weaver connects to the graph database: [Boot](#boot)); the gateway's
URL; the issuer the Weaver's service account signs in at; the graph database
([`GraphConfig`](../definitions/schemas/graph/graph_config.ml): its
kind, and what that kind needs to be reached, with the name of the environment
variable that holds its password where it takes one); where the Archivist listens; the file the
Weaver keeps its cursors in
([`CursorsPath`](../definitions/schemas/components/schemas/cursors_path.ml)), on its
own disk; the port its health answers on; and how it logs. Whoever starts a Weaver writes
it: the launcher for the Weaver it starts, and anyone else to the same schema.

- **Started with no `--config`, with a path it cannot read, or with a document
  that is not the schema's, it refuses to start,** and says which: `unnamed`,
  `unreadable`, `not-json` or `invalid` under `boot` in
  [`definitions/tables/weaver/messages.ml`](../definitions/tables/weaver/messages.ml).
  A document that is not the schema's is refused for its first fault, by the
  way to the member at fault and why it is one, and never by a value found
  there. *Held by `weaver/tests/boot.rs` and `weaver/boot`.*

- **A graph that lives in one process's memory is refused.** It could not be
  shared with a reader of the graph. *Held by `weaver/boot`.*
- **Its service account is `XYNOLOG_OIDC_CLIENT_ID` and
  `XYNOLOG_OIDC_CLIENT_SECRET` in its environment** ([Environment](#environment)).
  With either unset or empty it refuses to start, and names what is missing,
  as `no-service-account` under `boot` in
  [`definitions/tables/weaver/messages.ml`](../definitions/tables/weaver/messages.ml).
  *Held by `weaver/tests/boot.rs`, and by `weaver/boot` for a half that is unset.*
- **The database's password is read from the variable its document names,**
  where that kind of database takes one: a Neo4j does, and a JanusGraph does
  not. With that variable unset or empty it refuses to start, and names the
  member and the variable, as `unset` under `boot` in
  [`definitions/tables/weaver/messages.ml`](../definitions/tables/weaver/messages.ml).
  *Held by `weaver/tests/boot.rs`, and by `weaver/boot` for a variable that is unset.*

## What it follows

A Weaver signs in as its service account, and is that one agent. It reaches
the bus through the gateway, and the record through the
Archivist's own surface.

- **It follows the record as a follower of it:** a cursor for each log it
  follows, moved by one; a delivered event taken as a hint; a sweep at its
  start and each time its stream opens after a drop
  ([TRANSPORT-CONTRACT.md § What repairs a passing frame](./TRANSPORT-CONTRACT.md#what-repairs-a-passing-frame)).
  It follows every resource's log and every conversation's, and no other
  (`follows` in
  [`definitions/tables/weaver/folded.ml`](../definitions/tables/weaver/folded.ml)):
  nothing in the vocabulary's log or a principal's is the graph's. Its stream
  names every event of the record.
  *Held by `images/packages/rust/weaver-follow/tests/weaver.rs`, `weaver/record` and `weaver/conversations`.*
- **Frames it fell behind and lost are swept for.** A Weaver so far behind its
  stream that frames are let go of before it reads them sweeps the record, as
  after a drop, and takes the events among them from it. Its stream did not
  drop, so `streamDrops` in its [health](#health) does not count it.
  *Held by `images/packages/rust/weaver-follow/tests/weaver.rs`.*
- **A log with no cursor is taken from its first event.** A Weaver with no
  cursors at all takes the whole record, and ends with the graph the record
  says. So a Weaver whose cursors name no conversation, because it was made
  before it followed them, takes them in by itself.
  *Held by `weaver/repair` and `images/packages/rust/weaver-follow/tests/properties.rs`.*
- **It reads the record from the Archivist's surface, as its service
  account:** the record by position (`GET /events`,
  `GET /events/resources/{resourceId}`,
  `GET /events/conversations/{conversationId}`)
  and a resource's annotations (`GET /resources/{id}/annotations`), whose
  answers follow a log's and a document's size and so are no bus reads; and the
  catalog and the list of conversations over the bus
  (`browse:resources-requested`, `browse:conversations-requested`, each a page
  at a time). It
  opens no file of the record.
  *Held by `weaver/repair` and `weaver/conversations`.*
- **A frame on a channel of the record that carries no recorded event is
  passed by,** and logged, as `frame-unrecorded` in
  [`definitions/tables/weaver/messages.ml`](../definitions/tables/weaver/messages.ml). Which log it
  was of cannot be said, so nothing is done for it: the next sweep reads the
  record.
  *Held by `images/packages/rust/weaver-follow/tests/weaver.rs`, and by `images/packages/rust/weaver-follow/tests/messages.rs` for its line.*
- **It answers one command,** `weave:rebuild` ([Rebuild](#rebuild)), and
  emits one signal, `weave:applied` ([What it has applied](#what-it-has-applied)).
  *Held by `weaver/repair`.*

## The fold

Each event the fold applies changes the graph in one way.
[`definitions/tables/weaver/fold_cases.ml`](../definitions/tables/weaver/fold_cases.ml) states each as a
history and the graph it leaves, and is the rule; this section says it in
prose.

A table holds the histories someone wrote. Xynolog's Weaver is held beyond
them by `images/packages/rust/weaver-follow/tests/properties.rs`: over histories a generator
makes, delivered in any order and some of them twice, its graph is what a
second fold, which shares nothing with it, says the record leaves.

- **Its fold applies the recorded events
  [`definitions/tables/weaver/folded.ml`](../definitions/tables/weaver/folded.ml) lists.** Every other event
  of a log it follows is taken as nothing: it changes nothing in the graph, and
  its cursor passes it. *Held by `images/packages/rust/weaver-follow/tests/folded.rs`, `images/packages/rust/weaver-follow/tests/weaver.rs` and `weaver/record`.*
- **`yield:created` puts the resource in the graph as its event records it:**
  its name, format, checksum and entity types from the payload, its storage
  URI where the payload has one, not archived; dated at the event's
  `timestamp`; and by the `wasAttributedTo` the payload records. The date is
  never the moment the Weaver applied the event, and who it is by is never
  made from who sent the event.
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs` and `weaver/record`.*
- **`mark:archived` and `mark:unarchived` set the resource's one flag.**
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs` and `weaver/record`.*
- **`mark:added` puts the annotation in the graph under the id its event gave
  it, by the creator the event records.** The record's creator is the party
  that asked for the annotation. The event's own `userId` is the party that
  sent it, which for work a person asked a worker for is the worker's agent;
  the graph never takes a creator from it.
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs` and `weaver/record`.*
- **A `mark:added` whose annotation records no creator is refused**
  ([What it has applied](#what-it-has-applied)).
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs`.*
- **`mark:removed` takes the annotation out.** Removing one that is not there
  changes nothing.
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs` and `weaver/record`.*
- **`mark:body-updated` applies its operations, in order, to the body the
  graph holds, and dates the annotation `modified` at the event's
  `timestamp`,** which is what the record's view does. `add` adds an item not
  already there, and a link it adds takes the place of the link the body
  holds: an annotation holds one link, the last one added; `remove` takes
  one out; `replace` puts one in another's place. An item is the same item as
  another of its type with the same `source`, or the same `value`.
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs`, `images/packages/rust/weaver-follow/tests/fold.rs` and `weaver/record`.*
- **`mark:entity-tag-added` and `mark:entity-tag-removed` change the
  resource's entity types, which are a set.**
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs` and `weaver/record`.*
- **`yield:turn-added` puts the turn in the graph, and its conversation with
  the first:** after the turn its event names, where it names one, so that two
  after one turn are two branches; and with the resource that is its message.
  The conversation is dated at its first turn's `timestamp`.
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs` and `weaver/conversations`.*
- **`conversation:run-started` has the conversation refer to each text the
  model was given,** once however many runs were given it.
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs` and `weaver/conversations`.*

### What the graph holds

[`definitions/tables/graph/codec_cases.ml`](../definitions/tables/graph/codec_cases.ml) states what is
stored of an annotation, a resource, a conversation and a turn, what each
stored thing is called,
which are required, and what is refused.
[`definitions/tables/graph/schema.ml`](../definitions/tables/graph/schema.ml) states the graph those rows
are in, as every store keeps it: each kind of node by its label, the
property it is one of its kind by and those a reader finds it by; each kind
of relationship, from which kind of node to which; and the stub.
[`definitions/tables/graph/store_cases.ml`](../definitions/tables/graph/store_cases.ml) states what
a store answers after what it was told, as every store must answer it.

- **A resource, an annotation and an entity type are each a node of its
  kind.** An annotation belongs to the resource it is on, references the
  resource it links to, and is tagged as each of its entity tags.
  *Held by `weaver/record`.*
- **So are a conversation and a turn of one.** A turn is part of its
  conversation, comes after another turn of it unless it begins it, and has a
  resource as its message; and a conversation was given each text a model was
  given in it. *Held by `weaver/conversations`.*
- **What a link, a turn or a conversation goes to and the graph has not been
  given yet is a stub:** a
  resource node with its id and the stub's marker, and nothing else. No read
  answers, lists, counts or follows it, and storing the resource fills it
  in. *Held by `weaver/record` and `weaver/repair`.*

- **Of an annotation:** its id, the resource it is on, its motivation, its
  selector as given, its creator, when it was made and last changed, who made
  it and what they say they made it with; its link to another resource,
  without the passage the link names; and its entity tags. A body item that is
  neither a link nor a tag is not held.
  *Held by `images/packages/rust/graph/tests/codec_cases.rs` and `weaver/record`.*
- **An agent is held as who it is, without a name,** a person and software
  alike, of an annotation and of a resource. A name is the directory's: the
  Archivist joins it onto every read, and it can change.
  *Held by `images/packages/rust/graph/tests/codec_cases.rs` and `weaver/record`.*
- **An update leaves the annotation the current one becomes with the changed
  fields replaced, and a store writes that whole:** a link or a tag the update
  took away goes with it. An annotation is never moved to another resource.
  *Held by `images/packages/rust/graph/tests/codec_cases.rs`, and by `images/packages/rust/graph-drivers/tests/store_cases/mod.rs` for what a store writes.*
- **Of a resource:** its id, name, entity types, format, checksum, storage
  URI, whether it is archived, when the record says it was created, who
  the record says it is by, and what it was made as, where it was made for a
  conversation. Who made it, and what it was made with, are the
  view's.
  *Held by `images/packages/rust/graph/tests/codec_cases.rs`.*
- **Of a conversation:** its id and when its first turn was recorded. **Of a
  turn:** which it is, of which conversation. Who wrote it, what it was
  written with, the conversation's name, and what its runs were shown, called
  and came to are the record's, which the Archivist answers
  ([ARCHIVIST.md](./ARCHIVIST.md#conversations)).
  *Held by `images/packages/rust/graph/tests/codec_cases.rs` and `weaver/conversations`.*
- **No store reads a clock.** Every date in the graph is one an event carried.
  *Held by `images/packages/rust/graph-drivers/tests/store_cases/mod.rs`, for the dates a store answers, and by `images/packages/rust/graph/clippy.toml` and `images/packages/rust/graph-drivers/clippy.toml`, for a store's source reading no clock.*
- **What a store answers after what it was told is what
  [`definitions/tables/graph/store_cases.ml`](../definitions/tables/graph/store_cases.ml)
  states:** a resource or an annotation stored again is the one it was; a
  deleted resource takes the annotations on it, and leaves a stub where
  another's link goes to it, or a turn or a conversation does; a listing is
  filtered, searched and ordered as
  it says; annotations are answered newest first; what refers to a resource is
  annotations and conversations in one order; a connection is made by a
  reference alone, and never by a conversation; and entity types are counted
  the most first.
  *Held by `images/packages/rust/graph-drivers/tests/store_cases/mod.rs`, for the in-memory store, for a Neo4j and for a JanusGraph.*

### Order

- **The events of one log are applied one at a time, in the order of
  their sequence numbers.** *Held by `weaver/record`.*
- **The events of different logs are applied in no fixed order.** A link
  can reach the graph before the resource it points at, and a turn before the
  resource that is its message, and the graph ends the same either way.
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs` and `images/packages/rust/weaver-follow/tests/properties.rs`.*
- **An event delivered again is applied once,** whether it comes again at
  once or after later ones.
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs`, `images/packages/rust/weaver-follow/tests/weaver.rs` and `images/packages/rust/weaver-follow/tests/properties.rs`.*

## What it has applied

For each log it follows a Weaver keeps a cursor: the last event of it
taken. It takes a log a run at a time, the run's events one by one in order.

- **It signals on `weave:applied` how far each run took a resource's log,**
  with the resource and the sequence number. A reader of the graph waits on
  that signal to know the graph has caught up with something it just saw
  recorded. It signals nothing of a conversation's log, which no reader waits
  on. *Held by `weaver/record`.*
- **What it signals for a resource only rises,** but where the resource is
  rebuilt. *Held by `weaver/record` and `images/packages/rust/weaver-follow/tests/properties.rs`.*
- **An event the graph cannot take as recorded is refused:** taken as nothing,
  its cursor passing it, and counted (`refused` in its [health](#health)).
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs` and `images/packages/rust/weaver-follow/tests/weaver.rs`.*
- **A refused event is refused alone.** The events beside it are applied.
  *Held by `images/packages/rust/weaver-follow/tests/fold_cases.rs` and `images/packages/rust/weaver-follow/tests/weaver.rs`.*
- **An event whose applying fails for any other reason stops its
  log there:** the cursor stays below it, the log's later events wait, the
  stop is counted (`stopped` in its [health](#health)), and the next sweep takes
  the log on from there. No other log waits for it.
  *Held by `images/packages/rust/weaver-follow/tests/weaver.rs`.*
- **It keeps its cursors across a restart, on its own disk,** in the file its
  document names, and never in the knowledge base. A cursor is never a
  correctness input: a Weaver with none takes every log from its first event
  and ends with the same graph. A cursor above the last event of its log means
  the record was rewound: the resource, or the conversation, is rebuilt
  ([Rebuild](#rebuild)).
  *Held by `images/packages/rust/weaver-follow/tests/weaver.rs`, `images/packages/rust/weaver-follow/tests/properties.rs` and `weaver/repair`.*

## Boot

A Weaver starts in this order: it reads its settings; signs in; asks the
knowledge base which it is, on a stream that names nothing it answers;
connects to the graph database; subscribes to every event of the record;
opens its health port; sweeps the record once its stream is open; runs
reconcile once that sweep is done.

- **It signs in once, and gives up when the gateway does not answer.** It
  exits with a status other than 0, having said which address did not
  answer. Starting it again is left to whatever supervises it.
  *Held by `weaver/boot`; that it signs in once is held by no case.*
- **It serves the knowledge base its settings name, and no other.** Before it
  connects to the graph database it asks the knowledge base which it is
  (`browse:kb-requested`, which the Archivist answers from the committed
  `.xynolog/config.yaml`), and asks again while nothing answers there
  (`bus.peer-unavailable`). It asks on a stream of its own, which names that
  request's replies and not `weave:rebuild`, and closes it before it connects
  to the graph database. A request reaches every stream that names its
  channel, and fails at once only where it reaches none
  ([TRANSPORT-HTTP.md § POST /bus/emit](./TRANSPORT-HTTP.md#post-busemit)):
  no rebuild reaches a Weaver before it can answer one. Where the answer
  names another domain than its settings do, it refuses to start, naming
  both knowledge bases by their DIDs; where it is a failure, it refuses to
  start saying what failed. Either way it exits with a status other than 0
  having read and written nothing of the graph. Told to stop while it asks,
  it exits with status 0.
  *Held by `images/packages/rust/service/tests/knowledge_base.rs`, `weaver/tests/boot.rs`, for the stream it asks on, the order and its being told to stop while it asks, and `weaver/boot`.*
- **A knowledge base that answers with the domain its settings name is
  confirmed, and it says so in its log,** as
  [`definitions/tables/service_telemetry/messages.ml`](../definitions/tables/service_telemetry/messages.ml)
  states `confirmed`: with that domain, and the DID the knowledge base names
  its agent by. *Held by no case.*
- **It gives up when the graph database does not answer** within its connect
  deadline. *Held by `images/packages/rust/service/tests/connect.rs`.*
- **Its health answers before its first sweep is done,** and events recorded
  from then on are taken as they arrive, while the sweep and reconcile run.
  *Held by no case.*
- **A reconcile that fails does not end the Weaver.** The failure is logged
  and reported in its [health](#health), and the Weaver goes on following the
  record.
  *Held by `images/packages/rust/weaver-follow/tests/weaver.rs`; that the failure is logged is held by no case.*

## Reconcile

Reconcile finds what following the record cannot: a graph that no longer
holds what the Weaver once applied to it.

- **For every resource of the catalog, it compares the graph with the
  record,** and calls the resource divergent when: the graph has no such
  resource (`missing-node`); its archived flag differs (`archived-mismatch`);
  its entity types differ (`entity-types-mismatch`); the graph and the record
  do not hold the same annotations of it (`annotation-set-mismatch`); the
  record states no creator of an annotation in the graph
  (`annotation-creator-unrecorded`); or an annotation in the graph is not what
  the graph is to hold of the record's (`annotation-content-mismatch`).
  *Held by `images/packages/rust/weaver-follow/tests/reconcile.rs`, `images/packages/rust/weaver-follow/tests/weaver.rs` and `weaver/repair`.*
- **For every conversation of the knowledge base it does the same,** by the
  conversation's log, and calls it divergent when: the graph has no such
  conversation (`missing-conversation`); the graph and the log do not hold the
  same turns of it, each after the same one and with the same message
  (`conversation-turns-mismatch`); or they do not say a model was given the
  same texts in it (`conversation-given-mismatch`).
  *Held by `images/packages/rust/weaver-follow/tests/reconcile.rs`, and by `weaver/conversations`, for a conversation the graph lost.*
- **An annotation the record states no creator of is left out of what is
  compared, unless the graph holds it.** The fold refused it
  ([The fold](#the-fold)), so a graph without it is as the record leaves it.
  *Held by `images/packages/rust/weaver-follow/tests/reconcile.rs` and `images/packages/rust/weaver-follow/tests/weaver.rs`.*
- **Every divergent resource and conversation is logged as a warning, with its
  id and the reason,** in the words of the reason's `divergent` row in
  [`definitions/tables/weaver/messages.ml`](../definitions/tables/weaver/messages.ml).
  *Held by `images/packages/rust/weaver-follow/tests/messages.rs`.*
- **A graph the Weaver has just built is not divergent.** Whatever the record's
  read answers that the graph stores, the fold stored, and whatever the read
  adds of its own, the graph does not hold.
  *Held by `weaver/record`.*
- **A divergent resource or conversation is healed by rebuilding it from the
  record**
  ([Rebuild](#rebuild)), and is dated and attributed afterwards as it was
  before. *Held by `weaver/repair` and `weaver/conversations`.*
- **A resource the catalog lists and the record holds no events for is an
  orphaned view.** It is counted, and not healed: there is nothing to rebuild
  it from. *Held by `images/packages/rust/weaver-follow/tests/weaver.rs`.*
- **A graph that was cleared is rebuilt whole** by this pass, when the Weaver
  next starts. *Held by `weaver/repair`.*
- **It reports** how many resources it checked (`resourcesChecked`), how many
  conversations (`conversationsChecked`), how many of either
  were divergent (`divergent`), healed (`healed`), not healed because the
  rebuild stopped at an event it could not apply (`healFailures`), and
  orphaned (`orphaned`).
  *Held by `weaver/boot` and `weaver/repair`.*

## Rebuild

- **`weave:rebuild` naming a resource rebuilds that resource:** the graph loses
  the resource and the annotations on it, and the resource's log is taken
  again from its first event, in order, in the resource's own turn.
  *Held by `weaver/repair`.*
- **Another resource's annotation that links to the rebuilt one is not
  touched,** and is followed to it afterwards as before.
  *Held by `weaver/repair` and `images/packages/rust/weaver-follow/tests/weaver.rs`.*
- **Neither is a turn whose message it is, or a conversation it was given in.**
  *Held by `weaver/conversations`.*
- **A conversation is rebuilt as a resource is,** by itself, when reconcile
  finds it divergent: the graph loses it and its turns, and its log is taken
  again from its first event. No command names one.
  *Held by `weaver/conversations`.*
- **`weave:rebuild` naming none rebuilds the whole graph:** the graph is
  cleared, with no log's turn under way, and every log it follows taken
  again from its first event.
  *Held by `images/packages/rust/weaver-follow/tests/weaver.rs`, `images/packages/rust/weaver-follow/tests/properties.rs` and `weaver/repair`.*
- **It answers `weave:rebuild-ok` when every log it took again reached its
  end, refused events among them, and `weave:rebuild-failed` when one stopped
  at an event it could not apply,** or the record could not be read.
  *Held by `weaver/repair` and `images/packages/rust/weaver-follow/tests/weaver.rs`.*
- **A `weave:rebuild` whose payload is not its channel's is passed by:**
  nothing is rebuilt and nothing is answered, and it is logged with its first
  fault, as `rebuild-malformed` in
  [`definitions/tables/weaver/messages.ml`](../definitions/tables/weaver/messages.ml).
  *Held by `images/packages/rust/weaver-follow/tests/weaver.rs`, and by `images/packages/rust/weaver-follow/tests/messages.rs` for its line.*
- **A `weave:rebuild` among the frames a Weaver fell behind and lost is never
  answered,** and nothing is rebuilt for it: the sweep that makes up for those
  frames ([What it follows](#what-it-follows)) reads the record, and a command
  is no part of the record. *Held by no case.*

## Health

The answer is a [`WeaverHealth`](../definitions/schemas/weaver/weaver_health.ml).

- **`GET /health` answers `200` with a JSON object:** `status`; `kb`, the DID
  of the knowledge base it serves; `following`,
  what it says of how it follows the record: `sweep` (`pending`, `running`,
  `done`, or `due` while the record did not answer and a sweep waits to be
  tried again), `stopped` (how many logs a failed applying has
  stopped), `refused` (how many events it refused as recorded since it
  started) and `streamDrops`; and `reconcile`, a `phase` (`pending`,
  `running`, `done` or `failed`) with the pass's `summary` when it is done, or
  its `error` when it failed.
  *Held by `weaver/boot`.*
- **`kb` is the DID of the knowledge base it serves:** the one its settings
  name, which that knowledge base said it is before the Weaver connected to
  the graph database ([Boot](#boot)).
  *Held by `weaver/boot`.*
- **`status` is `ok` whenever the Weaver answers.** It says nothing of whether
  the Weaver can reach the gateway or the graph. *Held by no case.*

## Stopping

- **On SIGTERM a Weaver stops applying, closes what it holds open, and exits
  with status 0.**
  *Held by `weaver/boot`, and by `weaver/tests/boot.rs` for a Weaver told to stop while it signs in, while it asks the knowledge base which it is, and while it connects to the graph database.*

## Telemetry

- **A Weaver started with `OTEL_EXPORTER_OTLP_ENDPOINT` exports, as
  `xynolog-weaver`, exactly what
  [`definitions/tables/service_telemetry/telemetry.ml`](../definitions/tables/service_telemetry/telemetry.ml)
  lists for the weaver, and the rows of
  [`definitions/tables/sdk_telemetry/telemetry.ml`](../definitions/tables/sdk_telemetry/telemetry.ml)
  the first names for it under `sdk`.** Those are what every service says of
  its own process (when it started, how late its loop runs, its memory), a
  span for each frame it sends and each it receives on the bus, and a count
  of the frames it sent. Every span and metric it exports is one of those
  rows, of the row's kind, carrying only the row's attributes; and every one
  of those rows that its work can make arrives, with every attribute the row
  does not mark as conditional. All of it is exported under the resource the
  table's `resource` rows list for the weaver: its name, its version, and
  `xynolog.kb`, the DID of the knowledge base its document's `kb` names.
  *Held by `weaver/telemetry`.*
- **An event it logs while a span is current carries that span's trace and
  its own id** (`trace_id` and `span_id`), in either form of its log. One
  logged in no span carries neither.
  *Held by `images/packages/rust/logging/src/tests.rs`.*

## Environment

[`definitions/tables/service_environment/variables.ml`](../definitions/tables/service_environment/variables.ml) lists these for the Weaver, but the variables its document names.

A Weaver's own code reads these from its environment, beside its document,
and no others:

| Variable | What it is |
|---|---|
| `XYNOLOG_OIDC_CLIENT_ID`, `XYNOLOG_OIDC_CLIENT_SECRET` | Its service account at the knowledge base's issuer. Required |
| the variable its document names | The graph database's password. Required where the database is a Neo4j; a JanusGraph takes none, and its document names no variable. A stack the launcher starts names `NEO4J_PASSWORD`, and gives it the password the launcher keeps |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | The OTLP/HTTP collector its spans and metrics are exported to ([Telemetry](#telemetry)). Without it, and without the console exporter, it exports nothing and writes no span or metric anywhere |
| `OTEL_SERVICE_NAME` | The `service.name` its spans and metrics carry; `xynolog-weaver` when unset or empty |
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
line to the service's output for each frame it sends and receives.

What each telemetry variable does is what the Worker service's does
([WORKER-SERVICE.md](./WORKER-SERVICE.md#environment)).
*Held by `weaver/environment`.*

*Held by `weaver/boot`, `weaver/telemetry` and `weaver/environment`; that it reads no others is held by `images/scripts/check-service-environment.mjs`, which reads the source it is built from.*

## Not specified here

- **Telemetry of its own work.** No row of the telemetry table is of what a
  Weaver applies, fails to apply, heals or rebuilds: its health says those,
  and it exports no span or metric of them.
- **Events it does not follow.** `yield:cloned`, `yield:updated`,
  `yield:moved`, `yield:representation-added` and
  `yield:representation-removed` change what a view holds of a resource, and
  the graph is not told: a moved resource's storage URI in the graph is the
  old one, and what it holds of a resource's representations is the display
  as the resource was created with it. `frame:entity-type-added` and `frame:tag-schema-added` are of no
  resource, and the graph is not told of them either: the list of entity
  types a knowledge base has is the record's, which the Archivist answers
  from, and the graph keeps no copy of it.
- **A body update that fails.** A `mark:body-updated` whose annotation the
  graph does not hold is passed by, and counted as applied.
