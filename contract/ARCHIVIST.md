# The Archivist

This document specifies the Archivist as it is implemented: the files it keeps and their formats,
the commands it records, the reads it answers, the facts it publishes, its HTTP surface, and how it
boots. It describes current behaviour. Behaviour that is a known defect is not stated as a rule
anywhere below; it is listed under [Known defects](#known-defects), and a rule section that touches
one says what happens and links there.

Channel payloads are named in [the registry](../definitions/tables/bus/registry.ml); the bus conventions
this document relies on (`_userId`, `correlationId`, scopes, audiences) are in
[EVENT-BUS.md](EVENT-BUS.md). The HTTP surface's shapes are in
[its OpenAPI document](../definitions/archivist/openapi.ml). The job-lifecycle commands the
Archivist records are sent by the dispatcher and the workers, as [JOBS.md](JOBS.md) describes.

## The Archivist

**The Archivist keeps the knowledge base's record.** It has five jobs:

1. **Append events** to the event log, the system of record.
2. **Write content** to the working tree.
3. **Stage change** where a person can commit it.
4. **Keep the materialized views up to date** with the log.
5. **Serve browse requests** from the views, the log and the content.

It is the only process that mounts the knowledge base's working tree, and the only writer of the
log, the content and the views. It dials one thing, the gateway, for the bus. It holds no graph, no
vector store and no model: finding things is the Librarian's.

The Librarian reads the view files. Their formats are schemas in the spec, named where each file is
described below.

## Configuration

**The Archivist reads one document, named by its `--config` flag,** and defaults nothing. The
document is an [`ArchivistConfig`](../definitions/schemas/archivist/archivist_config.ml): the
gateway's URL, the issuer, the working tree's root, the state volume, the engine for each job and
each actor, the port of its HTTP surface, whether to skip the boot rebuild, the staging bounds, and
its log level and format. Its image passes `--config /etc/xynolog/archivist.json`, and the launcher
writes the document there, from the knowledge base's stack documents. Started without `--config`, or
with a path that names no file, no JSON, or a document the schema refuses, the Archivist writes the
refusal
[`definitions/tables/service_environment/boot_refusals.ml`](../definitions/tables/service_environment/boot_refusals.ml)
states to stderr and exits with status 1 before it serves.

The document carries no secret. The Archivist's own account at the issuer is the pair
`XYNOLOG_OIDC_CLIENT_ID` and `XYNOLOG_OIDC_CLIENT_SECRET`; without both it does not start.

**What the knowledge base says of itself is read from the tree,** not from the document: the
committed project file, `projectFile` in
[`layout.ml`](../definitions/tables/archivist/layout.ml), held to
[`ProjectConfig`](../definitions/schemas/kb_identity/project_config.ml). The Archivist reads three of its
keys:

| Key | Meaning |
|---|---|
| `project.name` | The knowledge base's name, which `browse:kb-requested` answers |
| `site.domain` | The knowledge base's identity: its DID is `did:web:<domain>`, and the audience of the tokens it accepts is `https://<domain>` with each `:` written `/` |
| `git.sync` | Whether changes are staged with git |

A project file that is not YAML, or does not hold to its schema, is refused, each place named, and
the Archivist does not start. A tree with no project file is named by its directory, stages nothing,
and declares no identity, so the Archivist does not start on it either.

**The engines** are the provider and model each job is done with when software does it, and each
Librarian actor asks, behind `browse:engines-requested`: for a `mark` job of each of the five
motivations, for a `yield` job, and for the two actors that call a model (`gatherer`, `matcher`),
a provider and a model, or nothing. The Archivist applies no fallback, and the launcher applies
none either: the knowledge base's Inference document states the engines whole, and the launcher
writes them into the document as they stand. It writes the same engines into a worker's document
as the engines it runs, and into the Librarian's as its two actors' engines. An engine is not a
principal: whichever worker claims a job does it, under its own account.

## The record on disk

Two trees:

| Tree | Where | Holds |
|---|---|---|
| The working tree | `root` | The content, and in the knowledge base's folder the event log. Committed by people |
| The state directory | `stateHome` | The views and projections, at its top: an Archivist serves one knowledge base, so the volume is that knowledge base's alone. Rebuilt from the log; never committed |

[`definitions/tables/archivist/layout.ml`](../definitions/tables/archivist/layout.ml) states what **the knowledge base's folder** is called, and every kind of file in it: the project file, the stack's documents, which the launcher reads and the Archivist does not, and the record. Of each kind it says where it is, what it holds, who writes it, whether it may change once it is written, and whether a knowledge base must have it. A file in the folder that is of no kind there is no part of the knowledge base. It states what each stream of the event log is called, too.

[`definitions/tables/archivist/derived.ml`](../definitions/tables/archivist/derived.ml) lists what is in the state directory: the views, the projections and the storage-uri index, which are made from the record and are no part of a knowledge base. This section says what each is, and leaves its path to those tables.

[`definitions/tables/archivist/example_cases.ml`](../definitions/tables/archivist/example_cases.ml) is a whole knowledge base, small and invented, with every kind of file and every recorded event, and what they add up to. An Archivist started on it comes to that.

### Identifiers and shards

A resource id is 1 to 128 characters of `A-Z`, `a-z`, `0-9`, `_` and `-`. An id is checked against
that rule wherever it becomes a file or directory name, and a name that fails it is refused. The
Archivist makes resource ids and annotation ids of 32 lowercase hex digits: at random, except for
a resource recorded by `POST /resources`, whose id its upload's key decides
([The HTTP surface](#the-http-surface)), and one made for a conversation, whose id its place in the
conversation or its content does ([Conversations](#conversations)).

A conversation's id is 1 to 128 characters of `a-z`, `0-9`, `_` and `-`. It has no capital, because it
names a directory: where the file system ignores case, two ids that differed in nothing else would name
the same one. Nor is it `aux`, `con`, `nul`, `prn`, `com1` to `com9` or `lpt0` to `lpt9`: a knowledge base
that holds a directory of such a name cannot be checked out on Windows. An id may begin with one of them
and go on. The ids of a conversation's turns, its runs and their tool calls name no file, and are held to a
resource id's rule. Whoever sends one of these ids chooses it, and nothing else a sender chooses for a
conversation names a file: a message's is its resource's id, and a given text's its checksum.

Files are spread over two levels of directories, `<ab>/<cd>`, by the **shard** of a key: a 16-bit
number written as four lowercase hex digits and split in two. It is computed over the key's UTF-16
code units: start at 0; for each unit, multiply by 31 and add the unit, keeping the low 32 bits as a
signed integer; take the absolute value; take it modulo 65536.
[`definitions/tables/archivist/shard_cases.ml`](../definitions/tables/archivist/shard_cases.ml) is the table
every implementation runs.

| File | Key |
|---|---|
| A resource's event stream, and its anchored texts | the resource id |
| A principal's event stream | the principal's DID |
| A conversation's event stream, and its messages' files | the conversation id |
| A resource's view | the resource id |
| A storage-uri index entry | the entry's `uri` |

### The event log

The event log is a set of **streams**, each the events of one thing, in the order they were
appended. A stream has a name, by what it is of, and a `directory` in the knowledge base's folder, both in
`streams` of [`layout.ml`](../definitions/tables/archivist/layout.ml):

| The stream of | Its name | Its events |
|---|---|---|
| A resource | `resources/<resourceId>` | Those with its `resourceId` |
| The vocabulary | `vocabulary` | `frame:entity-type-added` and `frame:tag-schema-added` |
| A principal: a person or an agent | `principals/<DID>` | `principal:profiled`, by the DID that is its `userId` |
| A conversation | `conversations/<conversationId>` | Those whose payload has its `conversationId`: `yield:turn-added`, `mark:conversation-named`, `conversation:run-started`, `conversation:tools-called`, `conversation:tool-returned` and `conversation:run-ended` |

The knowledge base has one vocabulary, so that stream is not sharded.
[The registry](../definitions/tables/bus/registry.ml) says of each recorded event which stream it is
in: its `stream` is what the stream is of, and the member of the event that says which one.

**A stream's name is the end of a link** ([`xyno-uri.md`](../drafts/xyno-uri.md)): after `xyno:`, the
knowledge base's DID and a `/`, it is the link to what the stream is of. The Archivist
[lists and reads](#the-http-surface) each stream by it, and a service that follows the record keeps
its place in each by it. The DID in a principal's is a
[`PrincipalDid`](../definitions/schemas/components/schemas/principal_did.ml), as it is spelled. Not
every file system can keep a DID as a directory's name, so a principal's directory is a hash of it,
and the events in it say whose it is.

A stream is a sequence of files named `events-NNNNNN.jsonl`, numbered from `000001` in six decimal
digits. A file holds at most 10,000 events; the next event opens the next file. The first file is
created empty, and its directory with it where there is none.

Two kinds of stream have other files in their directory ([The working tree](#the-working-tree)). A
resource's holds its anchored texts, each named by a checksum and `.json`. A conversation's holds its
messages' files, each named by a resource's id. Neither is ever an event file's name. What is said here
of a stream's files is said of its event files alone.

**A stored event is one line:** compact JSON in UTF-8, ended by a single newline. Its keys are the
event as the Archivist built it, then `id`, `timestamp` and `metadata`:

```
{"type":"mark:removed","resourceId":"<id>","userId":"did:web:…","instrument":[{"name":"iPad"}],"version":1,"payload":{"annotationId":"<id>"},"id":"<uuid>","timestamp":"2026-01-01T00:00:00.000Z","metadata":{"sequenceNumber":7}}
```

| Key | Value |
|---|---|
| `type` | The event type |
| `resourceId` | The resource whose stream the event is in. Absent from an event of any other |
| `userId` | The DID of whoever sent the command |
| `instrument` | What they did it with, by their own account ([What it was done with](#what-it-was-done-with)). Absent when they gave none |
| `version` | `1` |
| `payload` | The event's payload, as the registry names it for the type |
| `id` | A version 4 UUID, lowercase with hyphens |
| `timestamp` | When the event was appended: UTC, to the millisecond, `YYYY-MM-DDTHH:mm:ss.sssZ` |
| `metadata` | `{"sequenceNumber": n}` |

A payload key whose value is absent is not written. A command's correlation id is never written: the
log stores facts, not routing.

**An event is recorded once it is on the disk.** The events of one command that go in one stream are
appended together: written, and then **flushed**, which is to ask the system to put them on the disk
and to wait until it says that they are there. The name of each directory and file made for them is
flushed too. Until then no read and no view holds any of them, none is published, and the command is
not answered. An upload's events are appended one at a time, each so
([The HTTP surface](#the-http-surface)).

**The Archivist does the same wherever it runs.** It makes the operating system's ordinary flush call,
and it waits for that and for nothing else. How much a power cut can still take depends on the storage
under it: some says that bytes are on the disk before they are, or without putting them there at all,
and its answer is the same as any other's.

- **Storage that cannot flush a directory stops nothing.** The system says that it cannot with an error
  of its own, `EINVAL`. The Archivist then goes on, having flushed the file but not its name. A power
  cut there may take a file made shortly before, with all that is in it: an upload, or the events of a
  new stream. The Archivist logs this, with the directory, the first time that it meets it, which is
  at each start ([Boot and shutdown](#boot-and-shutdown)).
- **Any other flush of the log that fails ends the process,** with status 1, and the command is not
  answered. The system may have let go of what it could not put there, and a second flush would say
  that all is well. So what was written is taken back before the process ends, and the command, sent
  again, writes it anew.
- **A write that fails,** as when the disk fills, refuses the command, and what it wrote is taken back.
  When that fails too and an event of the command is left whole, the process ends as for a flush.
- **Appended together is not all or nothing.** An Archivist that stops before it has answered may
  leave some of a command's events, all or none. One that starts flushes the log it finds before
  anything is served from it, and an event it finds there is recorded like any other. The command may
  be sent again.

**Sequence numbers** count from 1 within a stream, one per event, in the order appended. After a
restart a stream's next number follows its last event. A write that fails, as when the disk fills,
or that a crash interrupts, may leave a last line that was cut short, or that is zeros, with no
newline. That line is ended with one before the next event is appended, by the process whose write
failed as by one started since. It is then read as any other line is. Where what is left is no event,
the next event takes the number the cut one would have had, and what was refused may be sent again. A
line that lacks its newline alone is an event.

**Reading.** A stream is read file by file in file-number order. Blank lines are skipped. A line is
an event when it is a JSON object that has each member a
[`StoredEventResponse`](../definitions/schemas/components/schemas/stored_event_response.ml) requires,
as its schema says that member is. What else the line holds, and what is in its `payload`, does not
decide it. A line that is anything else is logged and skipped: it is in no view, in no replay, in no
history, and its sequence number, if it carries one, is not counted. One that is not UTF-8, as a line
cut inside a letter is not, is skipped the same way: the lines around it are read, its stream is served
and appended to, and the Archivist starts. A read that fails for any reason but a missing file reports
the path it was reading.

A line that is no event is logged only when the views are rebuilt ([Boot and shutdown](#boot-and-shutdown)),
and not by any other read that skips it.

### The views

Where each file of this section is, is in
[`definitions/tables/archivist/derived.ml`](../definitions/tables/archivist/derived.ml).

**A resource's view** is a file of its own, a
[`ResourceView`](../definitions/schemas/components/schemas/resource_view.ml): the resource's descriptor,
its annotations (a [`ResourceAnnotations`](../definitions/schemas/components/schemas/resource_annotations.ml)),
and `lastSequence`, the sequence number of the last event applied. It is written as JSON indented by
two spaces, to a temporary file beside it that is then renamed onto the path, so a reader sees a
whole document or none.

**A view that cannot be read is never an answer.** A view file that cannot be read, that is not JSON,
or that lacks a member a `ResourceView` requires, is logged, with its path, and read as missing: the
view is built from the log for whoever asked, one resource or a list of them. The file is
left in place for the next write to replace. When the log cannot be read either, or the view files
cannot be listed when they have to be read, the read fails and why is logged: it is never answered as
if there were nothing.

**Three projections hold what the vocabulary's stream and the principals' add up to,** each JSON
indented by two spaces:

| In `files` | Schema | Holds |
|---|---|---|
| `entityTypes` | [`EntityTypesProjection`](../definitions/schemas/components/schemas/entity_types_projection.ml) | Every entity type added, each once, in dictionary order |
| `tagSchemas` | [`TagSchemasProjection`](../definitions/schemas/components/schemas/tag_schemas_projection.ml) | Every tag schema added, in dictionary order of `id` |
| `profiles` | [`ProfilesProjection`](../definitions/schemas/components/schemas/profiles_projection.ml) | Each principal's current name and since when, by DID, in the order of the DIDs' bytes |

A projection file that is absent reads as empty. Each is written as a view is: to a temporary file,
renamed onto the path.

**A conversation has no file here.** What the Archivist answers of one is what the events of its stream
add up to ([Conversations](#conversations)), before a restart and after it.

**Dictionary order** compares two names by their letters, whatever their accents and their case;
then puts an unaccented letter before an accented one; then a small letter before its capital. It
is the same in any locale.

**The storage-uri index** answers which resource holds the file at a place in the working tree. Every
file a resource holds has an entry, its display's and each other representation's. A path has one
entry, however the record spells its URI: the entry's `uri` is `file://` and the path from the root of
the working tree, with no `/` before it and no empty or `.` part, so `file://a/b.png` for
`file:///a//b.png`. Where a place has [more than one name](#the-working-tree), the path of each name
the record uses has an entry of its own. An entry is a file named by the SHA-256 of that `uri`'s UTF-8
bytes. It is a
[`StorageUriEntry`](../definitions/schemas/components/schemas/storage_uri_entry.ml), `uri` first, JSON
indented by two spaces, written as a view is.

### What each event changes

**What the record adds up to is worked out by four functions,** one for each kind of stream. Each takes a
state and the next event of the stream, in the order of their sequence numbers, and is the state after it.
[`lean/`](../lean/README.md) states them, in Lean, and proves some of what is so of every log. They are
shown here as they are there, and so is what each type, key, operation and word of theirs is: a page that
shows one otherwise is refused. To follow them takes no Lean.
[`definitions/tables/archivist/event_rule_cases.ml`](../definitions/tables/archivist/event_rule_cases.ml)
gives streams of a few events, each with what it adds up to, and Lean holds the functions to it.
[`definitions/tables/archivist/lean_event_rule_cases.ml`](../definitions/tables/archivist/lean_event_rule_cases.ml)
has more, which Lean writes: a stream for each way that a function could be wrong in one place and that no
case there would show.

**The notation is Lean's.** In a rule `e` is the event and `p` its payload, and the type `mark:archived` is
written `.markArchived`. Where what a rule reads is absent, the member it sets is absent too. What a rule
does not name stays as it was. A thing that a rule puts together says its type.

**A type is a schema's name, or one of these:**

| Type | Is |
|---|---|
| `View` | `ResourceView`, with `texts`, a list of `Representation`. The key of each there is its `contentChecksum`. |
| `Vocabulary` | `EntityTypesProjection` and `TagSchemasProjection`. Each has its list in dictionary order of the keys. |
| `Profiles` | `ProfilesProjection`. |
| `Run` | `ConversationRun`, with `steps`, a list of `ToolCallsMade`. |
| `ConversationSoFar` | `Conversation` without `title`, with `runs`, a list of `Run`. |

**A resource's state** has, as its `texts`, the [anchored text](#the-http-surface) of each content the
resource has had. No file holds those.

```lean
def changeResource (v : View) (e : Event) : View :=
  let v := { v with
    annotations.version := v.annotations.version + 1
    annotations.updatedAt := e.timestamp
    lastSequence := e.metadata.sequenceNumber }
  showText <| match e.payload with
  | .yieldCreated p =>
    let added : Representation := {
      mediaType := p.format
      checksum := p.contentChecksum
      byteSize := p.contentByteSize
      rel := .display
      language := p.language
      storageUri := p.storageUri
      instrument := e.instrument }
    { v with
      resource.name := p.name
      resource.entityTypes := orEmpty p.entityTypes
      resource.dateCreated := e.timestamp
      resource.wasAttributedTo := p.wasAttributedTo
      resource.generator := p.generator
      resource.instrument := e.instrument
      resource.isDraft := p.isDraft
      resource.wasDerivedFrom := p.generatedFrom.map (·.resourceId)
      resource.originatedFrom := p.originatedFrom
      resource.madeAs := p.madeAs
      resource.representations := v.resource.representations ++ [added] }
  | .yieldCloned p =>
    let added : Representation := {
      mediaType := p.format
      checksum := p.contentChecksum
      byteSize := p.contentByteSize
      rel := .display
      language := p.language
      storageUri := p.storageUri
      instrument := e.instrument }
    { v with
      resource.name := p.name
      resource.entityTypes := orEmpty p.entityTypes
      resource.dateCreated := e.timestamp
      resource.wasAttributedTo := p.wasAttributedTo
      resource.generator := p.generator
      resource.instrument := e.instrument
      resource.sourceResourceId := p.parentResourceId
      resource.representations := v.resource.representations ++ [added] }
  | .yieldUpdated p =>
    { v with
      resource.representations :=
        v.resource.representations.changeWhere (·.rel = .display) fun file =>
          { file with
            checksum := p.contentChecksum
            byteSize := p.contentByteSize
            instrument := e.instrument }
      resource.dateModified := e.timestamp }
  | .yieldMoved p =>
    { v with
      resource.representations :=
        v.resource.representations.changeWhere (samePlace ·.storageUri p.fromUri) fun file =>
          { file with storageUri := p.toUri }
      texts := v.texts.changeWhere (samePlace ·.storageUri p.fromUri) fun text =>
        { text with storageUri := p.toUri }
      resource.dateModified := e.timestamp }
  | .yieldRepresentationAdded p =>
    let added := { p.representation with
      instrument := e.instrument
      created := e.timestamp
      generator := agent e.userId }
    if added.rel = .anchoredText
    then { v with texts := v.texts.keepLast added }
    else { v with resource.representations := v.resource.representations.keepFirst added }
  | .yieldRepresentationRemoved p =>
    { v with
      resource.representations := v.resource.representations.remove p.checksum
      texts := v.texts.removeWhere (·.checksum = p.checksum) }
  | .markAdded p =>
    let added := { p.annotation with
      instrument := e.instrument
      body := orNone p.annotation.body }
    { v with annotations.annotations := v.annotations.annotations.keepFirst added }
  | .markRemoved p =>
    { v with annotations.annotations := v.annotations.annotations.remove p.annotationId }
  | .markBodyUpdated p =>
    { v with
      annotations.annotations :=
        v.annotations.annotations.change p.annotationId fun annotation =>
          { annotation with
            body := orNone (edit annotation.body p.operations)
            modified := e.timestamp } }
  | .markEntityTagAdded p =>
    { v with resource.entityTypes := v.resource.entityTypes.keepFirst p.entityType }
  | .markEntityTagRemoved p =>
    { v with resource.entityTypes := v.resource.entityTypes.remove p.entityType }
  | .markArchived _ => { v with resource.archived := true }
  | .markUnarchived _ => { v with resource.archived := false }
  | .jobAssigned _
  | .jobCancelAccepted _
  | .jobReleased _
  | .jobCompleted _
  | .jobFailed _
  | .jobCancelled _ =>
    v

def resourceState (id : String) (log : List Event) : View :=
  log.foldl changeResource {
    resource.«@context» := "https://schema.org/"
    resource.«@id» := id
    resource.name := ""
    resource.representations := []
    resource.archived := false
    resource.entityTypes := []
    annotations.resourceId := id
    annotations.annotations := []
    annotations.version := 0
    annotations.updatedAt := ""
    texts := [] }
```

**The vocabulary's state** is its two projections in one.

```lean
def changeVocabulary (k : Vocabulary) (e : Event) : Vocabulary :=
  match e.payload with
  | .frameEntityTypeAdded p =>
    { k with entityTypes := k.entityTypes.keepFirst p.entityType }
  | .frameTagSchemaAdded p => { k with tagSchemas := k.tagSchemas.keepLast p.schema }

def vocabularyState (log : List Event) : Vocabulary :=
  log.foldl changeVocabulary {
    entityTypes := []
    tagSchemas := [] }
```

**What principals are called** is one state, which every principal's stream adds to. It has them in the
order of the DIDs' bytes, whichever was added first.

```lean
def changeProfiles (k : Profiles) (e : Event) : Profiles :=
  match e.payload with
  | .principalProfiled p =>
    let added : Profile := {
      name := p.name
      since := e.timestamp }
    { k with profiles := k.profiles.insert e.userId added }

def profilesState (log : List Event) : Profiles :=
  log.foldl changeProfiles { profiles := {} }
```

**A conversation's state** has its runs' steps in the runs, which a
[`ConversationRunDetail`](../definitions/schemas/components/schemas/conversation_run_detail.ml) has beside
its run. No event of a conversation changes a file.

**An event of a conversation may not fit what came before it.** What a rule needs is in its `guard`s. Where
one of them is not so, there is no state, whatever comes after: the conversation cannot be read.

```lean
def changeConversation (c : ConversationSoFar) (e : Event) : Option ConversationSoFar :=
  match e.payload with
  | .yieldTurnAdded p => do
    guard (c.turns.hasNone p.turnId)
    guard (c.turns.has p.priorTurnId)
    guard (c.runs.has p.runId fun run => run.state = .«open»)
    let added : ConversationTurn := {
      turnId := p.turnId
      priorTurnId := p.priorTurnId
      message := p.message
      runId := p.runId
      «by» := agent e.userId
      instrument := e.instrument
      added := e.timestamp }
    some { c with
      turns := c.turns ++ [added]
      runs := c.runs.change p.runId fun run =>
        { run with
          state := .answered
          ended := e.timestamp } }
  | .markConversationNamed p => some { c with name := p.name }
  | .conversationRunStarted p => do
    guard (c.runs.hasNone p.runId)
    guard (c.turns.has p.answersTurnId)
    let added : Run := {
      runId := p.runId
      answersTurnId := p.answersTurnId
      given := p.given
      shownFromTurnId := p.shownFromTurnId
      callsShownFromTurnId := p.callsShownFromTurnId
      «by» := agent e.userId
      instrument := e.instrument
      started := e.timestamp
      state := .«open»
      steps := [] }
    some { c with runs := c.runs ++ [added] }
  | .conversationToolsCalled p => do
    guard (c.runs.has p.runId fun run => run.state = .«open»)
    guard (c.runs.has p.runId fun run => (run.steps.flatMap (·.calls)).takes p.calls)
    let added : ToolCallsMade := {
      said := p.said
      calls := p.calls
      «by» := agent e.userId
      instrument := e.instrument
      called := e.timestamp }
    some { c with
      runs := c.runs.change p.runId fun run => { run with steps := run.steps ++ [added] } }
  | .conversationToolReturned p => do
    guard (c.runs.has p.runId fun run => run.state = .«open»)
    guard (c.runs.has p.runId fun run => run.steps.any fun step =>
      step.calls.has p.callId fun call => call.result = none)
    let added : ToolCallResult := {
      outcome := p.outcome
      told := p.told
      «by» := agent e.userId
      instrument := e.instrument
      returned := e.timestamp }
    some { c with
      runs := c.runs.change p.runId fun run =>
        { run with
          steps := run.steps.map fun step =>
            { step with
              calls := step.calls.change p.callId fun call => { call with result := added } } } }
  | .conversationRunEnded p => do
    guard (c.runs.has p.runId fun run => run.state = .«open»)
    some { c with
      runs := c.runs.change p.runId fun run =>
        { run with
          state := p.outcome
          ended := e.timestamp
          reason := p.reason } }

def conversationState (id : String) (log : List Event) : Option ConversationSoFar :=
  log.foldlM changeConversation {
    conversationId := id
    turns := []
    runs := [] }
```

**A thing in a list is told apart by its key:**

| Of a list of | The key is |
|---|---|
| `String` | the text itself |
| `Representation` | `checksum` |
| `Annotation` | `id` |
| `TagSchema` | `id` |
| `ConversationTurn` | `turnId` |
| `Run` | `runId` |
| `ToolCallMade` | `callId` |

**What a rule does with a list, or asks of one:**

| Written | Is |
|---|---|
| `l.keepFirst a` | `l` with `a` at its end. `l` as it is, where a thing in it has `a`'s key. |
| `l.keepLast a` | `l` with `a` in place of the thing that has `a`'s key, or at its end where none has. `l` as it is, where `a` has no key. |
| `l.remove k` | `l` without what has the key `k`. `l` as it is, where `k` is absent. |
| `l.change k fun a => b` | `l` with `b` in place of `a`, the thing that has the key `k`. `l` as it is, where none has or `k` is absent. |
| `l.has k` | A thing in `l` has the key `k`. This is so, too, where `k` is absent. |
| `l.has k fun a => b` | The thing in `l` that has the key `k` is there, and `b` is so of it. This is so, too, where `k` is absent. |
| `l.hasNone k` | No thing in `l` has the key `k`. |
| `l.removeWhere (·.m = x)` | `l` without what has `x` as its `m`. |
| `l.changeWhere (·.m = x) fun a => b` | `l` with `b` in place of each `a` that has `x` as its `m`. |
| `l.insert k a` | `l`, which is by key and in the order of the keys' bytes, with `a` under `k`, in place of what was there. |
| `l.takes m` | No two things have one key, of those in `l` and those in `m` together. |

**What a rule says in a word:**

| Word | Is |
|---|---|
| `agent d` | The agent the DID `d` stands for: software or a person, as definitions/tables/principals/kind_cases.ml reads it, with `d` as its `@id` and nothing else. |
| `samePlace u v` | The storage URIs `u` and `v` are of one place in the working tree, however each spells it: their paths are alike, with no empty or `.` part. Not so where either is absent, or is no `file://` URI. |
| `orEmpty x` | `x`, or an empty list where it is absent. |
| `orNone x` | `x`, or nothing where it is an empty list. |
| `edit b ops` | The body `b` after each of `ops`, in order. An absent body is read as an empty list, and one that is no list as a list of it. `add` does nothing where an item is the same as its own. Otherwise it puts its item in the place of the `SpecificResource` the body holds, where its own is one too, and at the end where not. `remove` takes out the first item that is the same as its own. `replace` puts `newItem` in the place of the first that is the same as `oldItem`. An item is the same as another when it has that one's `type`; its `source`, of a `SpecificResource`, or its `value`, of any other; and its `purpose`, where that one names one. |
| `showText v` | `v`, whose representations hold one anchored text and no other: the one of `v.texts` whose `contentChecksum` is the `checksum` of the display. None, where there is no such text or no display. |

**And these are Lean's own:**

| Written | Is |
|---|---|
| `l ++ [a]` | `l` with `a` at its end. |
| `l.map fun a => b` | `l` with `b` in place of each `a`. |
| `l.any fun a => b` | `b` is so of a thing in `l`. |
| `l.flatMap (·.m)` | What the `m` of each thing in `l` holds, all in one list. |
| `guard b` | Where `b` is not so, the event does not fit what came before it. There is no state after it, and none after any that comes later. |
| `some s` | `s`, the state after an event that fits. |

**This is so of every log, but where a row says of which.** It is said of what the functions above come to
and, in the first row, of the numbers of a log's events. Of a conversation, it is so where that can be read:

| What is so | Proved as |
|---|---|
| **In a log that one copy of the knowledge base wrote, each event has a higher number than those before it,** whichever of a command's events a crash left, and whichever lines can't be read. | `numbers_rise` |
| **The `version` of a resource's annotations is how many events its log has.** | `version_is_count` |
| **No two annotations of a resource have one id.** | `annotations_apart` |
| **No event changes what an annotation points at,** or anything else of it but its body and when it was `modified`. One that is added under the id of one that was removed is another annotation. | `target_stays` |
| **A resource has one display at most, if only its first event makes one.** | `one_display` |
| **Each content of a resource has one anchored text at most.** | `one_text` |
| **The anchored text that a resource shows is of the content its display has.** | `shows_its_own` |
| **No two turns of a conversation have one id, and no two of its runs.** | `keys_apart` |
| **A run that is over stays exactly as it was,** whatever comes after it, as long as the conversation can be read. | `over_run_stays` |
| **A turn comes after one that was there before it,** or begins the conversation. | `after_one_there` |
| **A run that was answered has one turn as its answer, and any other run has none.** | `answered_once` |
| **The vocabulary has each entity type once, and each tag schema's id once.** | `vocabulary_apart` |
| **The vocabulary only grows:** whatever comes after, each entity type stays, and each tag schema's id. | `only_grows` |
| **Each DID has one profile, and they are in the order of the DIDs.** | `profiles_in_order` |

**Three things are worked out from the state,** and are no event's:

- **The storage-uri entries.** A resource has one for the place of each of its representations, and of each
  of its `texts`. One is written when a place comes to be the resource's. It is removed when the place is
  the resource's no longer, if the entry still names it. An archived resource keeps its own.
- **A conversation's title:** its `name` or, where it has none, the name of the resource that its first
  turn's message is.
- **What an agent is called,** which is read from the profiles when somebody asks.

**A resource's display is its content:** the representation whose `rel` is `display`, which is the file
it was created with. A resource has one, and may hold other representations beside it, each with a
`rel` that says what it is for ([`Representation`](../definitions/schemas/components/schemas/representation.ml)).
Where a representation is in the list says nothing. Of a resource whose view holds no `display`, no
other representation is read as one.

**A resource made for a conversation says what it was made as,** in its descriptor's `madeAs`: `message`,
`instructions` or `tool-definitions`, a
[`MadeAs`](../definitions/schemas/components/schemas/made_as.ml). The Archivist writes the word on the
event that makes the resource, and only for one it makes [for a conversation](#conversations). No upload
and no command states it: a `madeAs` in one is read past, as any member or field its schema does not name
is. A copy of such a resource is not one, and has none.

**A resource shows the anchored text of its present content, and no other.** An [anchored
text](#the-http-surface) belongs to the content it was read from, by its `contentChecksum`. The text of
a content is the one the stream last added for it, as the events since have left it. An event that
states no `contentChecksum` adds a text of no content, which is never shown; no upload makes such an
event. After each event the descriptor has the text of the content the display has then, and has none
where that content has none or there is no display. So new content takes the old one's text out of the
descriptor, and content that comes back brings its own with it, though no event adds one. A view built
again from the stream says the same. The view says nothing of the contents there were before, or of
their texts. Where those are asked for, as by an event that brings a content back or an upload of a text
read from one, they are read from the stream.

**A thing shows what it was made with.** An annotation, a resource and a representation each carry the
`instrument` of the event that made them, and none when that event has none. A later event's stays on
that event: an annotation whose body is changed goes on showing what it was made with, and so does a
resource whose display is given new bytes. The new bytes are a new representation, so the display shows
theirs.

**An append is four steps in order:** write the line; change the views; attach the annotation to the
event if its type calls for it ([Enrichment](#enrichment)); queue its fact for publishing
([Facts](#facts)). The changes to one resource's view are applied one event at a time.

When a resource has no view, the view is built from every event of its stream, in sequence order, by
whatever asks for it. A read that builds a view this way does not write it. So a resource without a
view, below, is one whose stream holds no event.

### The working tree

A resource's content is a file in the working tree, named by a **storage URI**: `file://` followed
by the file's path relative to the root. A URI that does not begin `file://` is refused:
`Invalid storage URI (must start with file://): <uri>`. So is any other that names the root itself
or has a `..` part, whether or not it leads out of the working tree:
`Invalid storage URI (must name a file inside the working tree): <uri>`.

**A caller names no hidden place.** Any other storage URI sent in an upload or a `yield` command is
refused when a part of its path begins `.` and is not `.` alone:
`Invalid storage URI (must not name a hidden file or directory): <uri>`. The event log, the project
file and git's own files are in such places. Characters that print nothing, those with Unicode's
`Default_Ignorable_Code_Point`, are passed over in finding where a part begins, since some file
systems pass over them in a name. The rule is for what is sent: a file the record already holds in a
hidden place is still served, and its resource can be cloned.

**The Archivist chooses the place of an anchored text, and of a file it makes a resource of for a
conversation.** The place of each kind is in the knowledge base's folder: `message`, `givenText` and
`anchoredText` in [`definitions/tables/archivist/layout.ml`](../definitions/tables/archivist/layout.ml).
A new event writes over an anchored text, and over neither of the others: a content has one anchored
text, and earlier ones are its versions.

- The Archivist fills the place in and records it as the file's `storageUri`. No sender names one.
- The bytes are stored before they are recorded. So a file at the place whose bytes are not the ones
  recorded for it was left by a crash or changed by hand, and the next upload that is accepted for that
  place puts it right, even one that records nothing new. No other file is stored over what is there,
  but an anchored text, as above.
- Where such a file is, is read from the record, and never taken from a command.
- Nothing takes one away. The anchored text of a content the resource had before stays where it is.

A `yield` command is refused for its storage URI, in any of these words, before the place is compared
with the display's or with those resources hold, and before what is there is looked at.

**A place may have more than one name.** Where the file system ignores case, `a.png` and `A.png` are
one place, and where it ignores how an accent is written, so are the two spellings of `é.png`. Where
`linked` is a link to the directory `sketches`, `linked/a.png` and `sketches/a.png` are one. It is
the file system that says which names are: where it keeps case apart, `a.png` and `A.png` are two
places. A link is itself a place of its own, whatever it leads to, and so is each hard link. What is
said here of a place **by whatever name** holds for all these names, though not for every name a disk
can give a place ([Known defects](#known-defects)). Anything else, but for [Staging](#staging), knows
a place by its URI's path alone.

**A resource keeps the places of its files.** From when the record says that a resource holds a file,
the [storage-uri index](#the-views) has an entry for its place, and no other resource is given that
place, by whatever name: not when the resource is archived, and not when the file is gone. There are
three exceptions: an entry that could not be written ([Known defects](#known-defects)); the places of a
resource whose stream and view could both not be read at the last start; and, where only the stream could
not be, those of the anchored texts of contents the resource had before, which its view does not name. No
sender names such a place, so no other resource is given it. Only a `yield:moved` or a
`yield:representation-removed` gives a place up, and no command records either yet. Files are taken into
the record at one place one at a time, however they come: when two are sent to it at once, or one for
two resources, only one is recorded, and the other is refused. The same message, or the same text given to
a model, sent twice at once is one resource, and both uploads are answered with it.

A **checksum** is the SHA-256 of the content's bytes, in lowercase hex.

- **Storing** content streams it to a temporary file beside its place, hashing and counting as it goes,
  flushes it, and gives it the place's name only where nothing has that name. First an empty file is
  made there, which cannot be done where anything is. Then, once that very file is seen to be there
  still, and empty, the temporary file is renamed onto it. So whoever reads there may find it empty for
  that moment, but never finds a part of the content, and nothing that was there before is replaced.
  What somebody saves there in that moment may be ([Known defects](#known-defects)). No hard link is
  made: some file systems have none. A file of the same bytes that is there is left as it is, and
  flushed. Directories above the place are created.
- **Storing a file whose place the Archivist chooses** replaces a file of other bytes, or an empty one,
  that is at its place, whether the upload is the first of it or is sent again. No sender names such a
  place, so nobody keeps a file of their own there. No empty file is made: the temporary file is flushed
  and renamed onto the place, so whoever reads there finds the bytes that were there or the new ones,
  whole. The rest is as for other content.
- **Registering** content reads the file already at a URI, hashes it, and refuses it if it is not
  the checksum expected: `Checksum mismatch for <uri>: expected <8 characters>... but got <8
  characters>...`, followed by a second line saying the file differs from the recorded checksum. It
  then flushes the file and stages it.
- **Moving** renames the file, creating directories above the destination.

**Content is on the disk before the event that names it.** A stored or registered file is
[flushed](#the-event-log) before that event is appended, and so is its name, with those of the
directories on the way to it. A flush of content that fails refuses the upload or the command, as a
write that fails does: nothing has been recorded of it. A directory that the storage cannot flush
refuses nothing.

The file of a message, a given text or an anchored text that is sent again is named by an event already.
It is flushed all the same, with its name, before the upload is answered or records anything more, whether
it was put right or found right. When that flush fails, the upload is refused, and the record stays as it
was.

### Staging

Staging records the working tree's changes where a person can commit them. When the knowledge base
syncs git, that is the git index; when it does not, nothing is staged and no git runs.

- **At boot,** the Archivist asks git whether the root is inside a work tree. If git cannot be run or
  answers no, the Archivist refuses to start: `The knowledge base's project file says git.sync is
  true, and <root> is not a git checkout (<why>). Make it one (git init), or set git.sync to false.`
- **A stage is queued,** and its caller has already succeeded. Pending paths are staged together,
  each once, by one `git add`, after `staging.flushMs` with no new change and never more than
  `staging.maxWaitMs` after the oldest pending change. Staged: a registered content file, a file
  added to a resource, an anchored text among them, a message's file and a text's given to a model, a
  new stream's directory, and the log file after each append. Of a new resource or a new conversation it
  is the first event file, and not the directory, which may hold the temporary file of an anchored text
  or a message that is being stored. A content file is given to git by
  its path with no link on the way to it: git refuses a path that goes through one, and its whole batch
  with it until that path is out of it. Each path is given as a name and not as a pattern, so that a
  file with a `*`, a `?` or a `[` in its name brings in no other that the name would match.
- **A path that git refuses costs no other its place.** git stages nothing of a command with such a
  path in it, so the rest of the batch is given to git again without it. git refuses a file that it does
  not hold yet and that is gone by then, and one that a link leads to outside the working tree.
- **What is not staged is a degradation, not an error:** it is logged and counted, and nothing is told
  to the caller. A path refused alone is named in the log. What was not staged because git's index was
  locked is queued again.
- **git runs one command at a time per repository.** A command that finds the index locked is tried
  again after 50, 100, 200, 400, 800 and 1600 milliseconds.
- **A move waits for everything pending,** then renames the file, then tells git: it unstages the old
  path and stages the new. If git cannot be run or finds no repository, the move fails with the boot
  refusal's message; any other failure of git is a degradation.
- **The current branch** is read from git when asked. It is none when the knowledge base does not
  sync git, and none in a checkout with no commit.

The views and projections are outside the working tree and are never staged.

## Commands

The Archivist records what it is told on these channels. Every command carries `_userId`, the DID of
its sender, which the gateway sets. A reply carries the command's correlation id. A reply whose JSON
is larger than a bus message may be, `POST /bus/emit`'s `x-xynolog-limits.maxBodyBytes` in the
gateway's [API](../definitions/gateway/paths/emit_on_bus.ml), is not sent: the operation's failure channel
is answered at once, with `{message}`, `The answer could not be sent: it is <n> bytes, and a bus
message may be <maxBodyBytes>`. Any other reply that cannot be sent, as one within that size whose
frame is not, is answered there once the transport gives up, with `The answer could not be sent: `
and why. **A `mark:commit-ok` that the transport gives up on is not:** it is logged, and nothing is
answered. The batch is recorded, and its failure channel would say that it was refused. Whoever is
not answered sends the batch again ([WORKER-CONTRACT A5](WORKER-CONTRACT.md#committing-annotations)).
A failure that cannot be sent is logged.

| Command | Reply | On failure | Appends |
|---|---|---|---|
| `yield:create` | `yield:create-ok` `{resourceId}` | `yield:create-failed` | `yield:created`, then its [link](#resources): `mark:body-updated` when the command names a source annotation, or `mark:added` when it is for a job and names none |
| `yield:clone-persist` | `yield:clone-persist-ok` `{resourceId}` | `yield:clone-persist-failed` | `yield:cloned` |
| `yield:update` | `yield:update-ok` `{resourceId}` | `yield:update-failed` | `yield:updated` |
| `mark:create-request` | `mark:create-ok` `{annotationId}` | `mark:create-failed` | `mark:added` |
| `mark:commit` | `mark:commit-ok` `{persisted, annotationIds}` | `mark:commit-failed` | `mark:added`, one per new annotation |
| `mark:delete` | `mark:delete-ok` `{annotationId}` | `mark:delete-failed` | `mark:removed` |
| `mark:update-body` | none | `mark:body-update-failed` | `mark:body-updated` |
| `bind:update-body` | `bind:body-updated` | `bind:body-update-failed` | `mark:body-updated` |
| `mark:archive` | `mark:archive-ok` | `mark:archive-failed` | `mark:archived` |
| `mark:unarchive` | `mark:unarchive-ok` | `mark:unarchive-failed` | `mark:unarchived` |
| `mark:update-entity-types` | `mark:update-entity-types-ok` | `mark:update-entity-types-failed` | `mark:entity-tag-added` per type added, then `mark:entity-tag-removed` per type removed |
| `frame:add-entity-type` | `frame:entity-type-add-ok` `{changed}` | `frame:entity-type-add-failed` | `frame:entity-type-added`, when the type is new |
| `frame:add-tag-schema` | `frame:tag-schema-add-ok` `{changed}` | `frame:tag-schema-add-failed` | `frame:tag-schema-added`, when the vocabulary holds no equal schema under its id |
| `principal:profile` | none | none | `principal:profiled`, when the name is new |
| `yield:add-turn` | `yield:add-turn-ok` | `yield:add-turn-failed` | `yield:turn-added` |
| `mark:name-conversation` | `mark:name-conversation-ok` | `mark:name-conversation-failed` | `mark:conversation-named`, when the name is new |
| `conversation:start-run` | `conversation:start-run-ok` | `conversation:start-run-failed` | `conversation:run-started` |
| `conversation:call-tools` | `conversation:call-tools-ok` | `conversation:call-tools-failed` | `conversation:tools-called` |
| `conversation:return-tool` | `conversation:return-tool-ok` | `conversation:return-tool-failed` | `conversation:tool-returned` |
| `conversation:end-run` | `conversation:end-run-ok` | `conversation:end-run-failed` | `conversation:run-ended` |
| `job:append` | `job:append-ok` `{count, events, made?}` | `job:append-failed` | the [job event](#a-job) it carries, when the log has as many of the job's events as it says |

A failure reply is `{message}`, the reason in words. [`definitions/tables/archivist/messages.ml`](../definitions/tables/archivist/messages.ml) states the words of each refusal this document quotes, of each error its HTTP surface answers with, and of each message it logs that a reader relies on; `<channel>` in a refusal is the command's channel. Commands on one channel are handled one at a
time, in the order they arrive; commands on different channels are not ordered against each other. What
is sent of one conversation, on whichever of its channels and by upload, is handled one at a time.
Appends never interleave: the events of a command that go in one stream are
[on the disk](#the-event-log), their views changed and their facts queued before the next append is
begun, whichever channels they came on. A command that carries no `_userId` is refused, or
dropped when its channel has no reply.

**A resource the Archivist does not hold has no log, and no command begins one for it** but the one that
makes the resource. A command that would record an event of any other fails with `code` `not-found` and
message `Resource not found`. That is looked at in the step that appends, so nothing comes between.

### Attribution

Every recorded resource and annotation says who is behind it. The **requester** is whom it was done for;
the **executor** is who sent the command, a person or software alike. They differ when a command is sent
for a job: the requester is then whoever the job is for, who asked for it, or, where a
[rule](STEWARD.md#the-rules) did, whom that rule says it is for.

- `creator` is the requester, as an agent.
- `generator` is the executor, as an agent: who made it.
- `wasAttributedTo` is the executor alone when it is also the requester, otherwise the creator then
  the executor.

**No command and no upload says any of the three.** The Archivist derives them from the DID the
gateway verified and from its own log. An agent is recorded as who it is and nothing else: its `@id`,
that DID, and its `@type`, `Software` for a DID of the form `did:web:<domain>:agents:<subject>` and
`Person` for any other. Its name is not recorded with it: a reply gives it ([Browse](#browse)). A
command or an upload that has one of the three all the same is not refused for it. It is read past, as
any member or field its schema does not name is. An [annotation](#annotations) that has one is refused.

**A write for a job** names the job and the attempt its sender holds, `jobId` and `attempt`: a
`yield:create`, a `mark:commit`, a `mark:create-request`, or [an upload](#the-http-surface). No write has to
be for a job, and anybody may write for one they hold. It is checked against the log of the resource it
writes on, or, for one that makes a resource, of the resource it names in `generatedFrom.resourceId`. When
the first event of that log is a `yield:created` that cites the job, the job made the resource, and it is
the log of the resource that was made from, `generatedFrom.resourceId` there, that says how the job stands.
The first of these that is so refuses it, and nothing is stored or recorded:

1. It has one of the two and not the other: `<channel> refused: a write for a job names both \`jobId\` and
   \`attempt\``.
2. It makes a resource and names none it was made from: `yield:create refused: a create citing a job must
   name the source resource its job was assigned on (generatedFrom.resourceId)`.
3. The log holds no `job:assigned` of the job, and the job did not make the resource: `<channel> refused:
   cites job <id>, but the log of <resourceId> holds no assignment of it, and the job did not make it`.
4. The `holder` of the job's last `job:assigned` is not the sender: `<channel> refused: job <id>'s recorded
   holder is <did>, not the writer <did>`.
5. The attempt is not that `job:assigned`'s, or [is over](#a-job): `<channel> refused: attempt <n> of job
   <id> is not open`.
6. It is not [what the job is for](#what-a-job-is-for): `<channel> refused: job <id> does not ask for this
   of <resourceId>`.

The requester is the `requester` of that `job:assigned`. **It is checked twice:** before any bytes are
stored, and again in the step that appends, which nothing comes between. So once an attempt's end is in the
log, nothing more is recorded for that attempt, in any log. A further file of an upload for a job is not
recorded for the attempt: it is the principal's own addition to a resource that is made, its event names no
job, and it is recorded though the attempt has ended since.

### What it was done with

**`instrument` is what the sender did a thing with, by their own account:** a model and how it was
set, an application, a pen, each an
[`Instrument`](../definitions/schemas/components/schemas/instrument.ml). Who the sender is, the
gateway verified. Of this the record says only that they said it.

- **A command states it,** on the channels
  [`definitions/tables/bus/registry.ml`](../definitions/tables/bus/registry.ml) lists under
  `instrument`, and so does [an upload](#the-http-surface). It is about the act, and so is a member of
  the command, beside what it asks for, and never of an annotation it carries.
- **It is recorded as stated,** on the event, beside `userId`. A command that appends several events
  has it on each: every annotation of a `mark:commit`, the link a `yield:create` makes from its source
  annotation, the archiving of a clone's source. No payload repeats it.
- **Left out, it is absent** from the event and from what the event made. There is no other way to
  say nothing: an empty list is refused.
- **It is bounded:** how many things, how many settings each has, and how long each text and each
  setting's name is, as the schema says. One past a bound is refused before anything is recorded.
- **Two are the same** when they hold the same things in the same order, each with equal members. The
  order of the names in `settings` says nothing, and a number is its value: `0` and `0.0` are one.

### Resources

**A name is given at a length that is bounded:** it is not empty, and has at most as many code points as
[`ResourceUpload`](../definitions/schemas/components/schemas/resource_upload.ml) says. That holds for the
name in an upload, in `yield:create`, `yield:clone-create` and `yield:clone-persist`, and for the `title` of
a job that makes a resource. Any other is refused, saying the limit, before anything is stored or recorded.
What the record holds is read and answered whatever the length of its name.

**`yield:create`** records a resource whose content is already in the working tree at `storageUri`.

- One for a job is held to [what a write for a job is](#attribution). **A job makes one resource,** whose
  id is the first 32 hex digits of the SHA-256 of the compact JSON array `[jobId]`: whoever made it, how, and
  in which attempt says nothing of it. When that resource is there and the command would record what the
  event that made it holds, the same fields, [the same `instrument`](#what-it-was-done-with) and the same
  checksum among them, it records no resource and is answered as the first was. Otherwise it is refused:
  `yield:create refused: job <id> has made <resourceId>, from other fields or other content`. Both come
  before the place is looked at.
- The place is no resource's yet, [by whatever name](#the-working-tree): otherwise `Another resource is
  at this storage URI: <uri>`, whether or not its file is still there, and before what is there is
  looked at.
- The `format` is one that a `Content-Type` can carry, since that is what
  [a read of the file](#the-http-surface) answers it as: it holds no ASCII control character but a tab. A
  `format` that holds one, as a line break is, is refused, naming the field, before the content is looked
  at.
- The content is registered against the command's checksum.
- The event's payload is `name`, `format`, `contentChecksum`, `contentByteSize`, `storageUri`,
  `entityTypes` (empty when none), `language` when given, `isDraft` (`false` when not given),
  `jobId` when the command is for a job, `generatedFrom` when the command names the source resource
  (with `annotationId` when it names the source annotation too), `generationPrompt` and `originatedFrom` when given,
  `generator`, `creator`, `wasAttributedTo`.
- **The new resource is then linked** from what it was made from, before the reply is sent:
  - from the source annotation, when the command names one with its resource: a `mark:body-updated` adding a
    `SpecificResource` whose `source` is the new resource, with `purpose` `linking`;
  - from the source resource, when the command is for a job and names no annotation: a `mark:added` of the
    annotation [`definitions/tables/annotations/builder_cases.ml`](../definitions/tables/annotations/builder_cases.ml)
    states of a resource as a whole, `motivation` `linking`, whose body is that same `SpecificResource`, with
    the job's `jobId`. Its `id` is derived as that of any annotation a job makes
    ([WORKER-CONTRACT A2](WORKER-CONTRACT.md#committing-annotations)), with the empty string as its `anchor`.

  A command that names an annotation of a resource the Archivist does not hold is refused, `code`
  `not-found` and message `Resource not found`. When the link cannot be recorded, the command fails with why.
  The resource is there by then, so a create for a job that is said again records the link that is missing,
  and no second one. A link that somebody has removed since is not missing.

**`yield:clone-persist`** records a copy: as `yield:create`, without the job rules, `isDraft` and
`originatedFrom`, and with `parentResourceId` in place of the generation fields. The requester is
the sender.

**`yield:update`** gives a resource's display new bytes: it registers the content at `storageUri` and
records its checksum and size. Where the resource's display is at another place, or the record holds
no display of it: `The resource's display is not at this storage URI: <uri>`.
A resource made for a conversation keeps the content it was made with: `The content of resource
<resourceId> does not change: it was made as <madeAs>`. To say a message differently is another turn.

**`mark:archive`** records that a resource is archived, and **`mark:unarchive`** that it no longer is.
Recording it is all either does: no file is removed or looked for, and an archived resource's content
stays where it is. A member the command's schema does not name is read past, a storage URI too.

**`mark:update-entity-types`** carries the resource's current types and the types it should have.
Every type to add must be in the vocabulary: `Entity type not registered: <types>`. Nothing is
recorded when one is not.

### Annotations

An annotation is recorded as sent, with `creator`, `generator` and `wasAttributedTo` set by
[attribution](#attribution). One that arrives with any of the three, or with an `instrument` of its
own, is refused: `<channel> refused: \`<member>\` on annotation <id> is set by the knowledge base,
never sent on an annotation`, where the member is the first it has of `creator`, `generator`,
`wasAttributedTo` and `instrument`. What it was made with is stated
[on the command](#what-it-was-done-with).

**`mark:create-request`** carries the parts of an annotation, and the Archivist assembles it: a new
id, `created` and `modified` at the time of assembly, and the request's motivation, target and body.
The target's resource must have content that can be annotated: `"<media type>" cannot be annotated`. One whose view holds no display names no media type: it fails with `code` `not-found` and message `Resource not found`.
The reply follows the append.

**`mark:commit`** records a batch. An annotation whose id the resource's view already holds is
skipped, so a batch sent twice records once. The reply's `persisted` and `annotationIds` are the batch as
sent, whether or not each was new.

**An annotation is recorded on the resource it targets.** One whose target's `source` is another resource
than the command's `resourceId` is refused: `<channel> refused: an annotation is recorded on the resource it
targets, <source>, and not on <resourceId>`. The `mark:added` of an annotation that is made
[for a job](#attribution) says so, by its `jobId`.

**What is deleted while a job runs stays deleted.** A commit that cites a job also skips an annotation
that the resource held until it was removed, after the job was first taken or, on a resource the job
made, at any time. A removal of what the resource does not hold removes nothing. The job's holder may
send a batch again ([WORKER-CONTRACT A5](WORKER-CONTRACT.md#committing-annotations)), and a later attempt
may make the same annotations: neither brings back what somebody has deleted
since. A job first taken after the removal records the annotation, and so does a commit that cites
no job.

**`mark:delete`** and **`mark:update-body`** record the removal or the body operations as sent.

**`bind:update-body`** is `mark:update-body` with a reply: `bind:body-updated` once the event is
recorded.

### Conversations

**A conversation is its turns and its runs,** as [its stream](#the-event-log) records them.

- A **turn** is a message, by the resource that is the message and the checksum that resource's content
  then had. It says which turn it comes after. One that says none is a beginning of the conversation, and a
  conversation may have several, as any turn may have several after it.
- A **run** is a model given the conversation to answer one of its turns. It is recorded as it goes: what
  the model was given and shown, the tools it called, what each call came to, and how the run ended. A run
  that answers is ended by the turn that is its answer, and leaves no other end. Any number of runs may
  answer one turn. A run with no end is under way, or was cut off, and nothing in the record tells the two
  apart: an application that starts again ends the runs it left open.

A conversation begins with its first turn. Each event says who sent it and
[what they did it with](#what-it-was-done-with), as any event does. Anyone who may open the knowledge base,
a person or an agent, may add to any conversation, and no role is asked for.

**Two resources are made for conversations,** each at a place
[the Archivist chooses](#the-working-tree) and under an id no sender chooses:

- **A message,** made with its turn by [`PUT /conversations/{conversationId}/turns/{turnId}`](#the-http-surface).
  Its id is the first 32 hex digits of the SHA-256 of the compact JSON array `[conversationId, turnId]`.
- **A text given to a model,** its instructions or its tool definitions, made by
  [`POST /given-texts`](#the-http-surface). Its id is the first 32 hex digits of its checksum, so the
  same text is one resource, whoever sent it and in however many conversations it was given.

[`definitions/tables/archivist/conversation_file_cases.ml`](../definitions/tables/archivist/conversation_file_cases.ml)
is the table both are held to. Such a resource is otherwise like any other: it has a stream and a view, it
can be annotated, archived, copied and given further files. Archiving a message marks its resource, and its
turn and its file stay.

#### What is recorded, and what is refused

**`accept` says it, of each command about a conversation:** which events are recorded, or which refusal
there is. [`lean/`](../lean/README.md) states it and each rule below, and proves what is promised at the
end. A command is recorded or refused, and one that is refused records nothing.
[`definitions/tables/archivist/ask_cases.ml`](../definitions/tables/archivist/ask_cases.ml) gives
conversations, what is asked of each, and what comes of that; Lean holds the rules to it, and the
[conformance suite](../conformance/ocaml/archivist/README.md) an Archivist.
[`definitions/tables/archivist/lean_ask_cases.ml`](../definitions/tables/archivist/lean_ask_cases.ml) has
more, which Lean writes: one for each way that a rule could be wrong in one place and that no case there
would show.

**The notation is that [above](#what-each-event-changes).** In a rule `r` is the record and `q` the command,
and `yield:add-turn` is written `.yieldAddTurn`. What a command needs is looked at in the order that is
written here, so one that could be refused for two things is refused for the first.

```lean
def accept (r : Record) (asked : Asked Command) : Or (List Recorded) := do
  if r.log.any fun e => e.userId = asked.sender ∧ asked.ask.says e.payload then return []
  let payloads ← match asked.ask with
    | .yieldAddTurn q => addTurn r q
    | .markNameConversation q => nameConversation r q
    | .conversationStartRun q => startRun r q
    | .conversationCallTools q => callTools r q
    | .conversationReturnTool q => returnTool r q
    | .conversationEndRun q => endRun r q
  return payloads.map fun payload => {
    userId := asked.sender
    instrument := asked.ask.instrument
    payload }
```

**What is sent again is recorded once.** The sender chooses the ids, a turn's and a run's within the
conversation, and a call's within its run. A command that its sender has sent before is answered as the first
was, and `q.says p` is whether the event of payload `p` is the one that `q` had recorded. What it was done
with is not compared: the first recorded stands. A number within a call's arguments is its value: `5` and
`5.0` are one. A conversation's name has no id: it is recorded whenever it is not the one the conversation
has, so also when it had that one before.

```lean
def Command.says (q : Command) (p : Payload) : Bool :=
  match q, p with
  | .yieldAddTurn q, .yieldTurnAdded p =>
    q.turnId = p.turnId ∧ q.priorTurnId = p.priorTurnId ∧
    q.resourceId = p.message.resourceId ∧ q.runId = p.runId
  | .conversationStartRun q, .conversationRunStarted p =>
    q.runId = p.runId ∧ q.answersTurnId = p.answersTurnId ∧
    q.givenResourceIds = p.given.map (·.resourceId) ∧
    q.shownFromTurnId = p.shownFromTurnId ∧ q.callsShownFromTurnId = p.callsShownFromTurnId
  | .conversationCallTools q, .conversationToolsCalled p =>
    q.runId = p.runId ∧ q.said = p.said ∧ q.calls.byValue = p.calls.byValue
  | .conversationReturnTool q, .conversationToolReturned p =>
    q.runId = p.runId ∧ q.callId = p.callId ∧ q.outcome = p.outcome ∧ q.told = p.told
  | .conversationEndRun q, .conversationRunEnded p =>
    q.runId = p.runId ∧ q.outcome = p.outcome ∧ q.reason = p.reason
  | _, _ => false
```

**`yield:add-turn`** adds a turn whose message is a resource already there, whatever it was made as. A turn
whose message is not there yet is [uploaded with it](#the-http-surface).

```lean
def addTurn (r : Record) (q : YieldAddTurnCommand) : Or (List Payload) := do
  let c := r.conversation
  need (c.turns.hasNone q.turnId) (.idTaken (kind := "turn") (id := q.turnId))
  let message ← r.needContent q.resourceId .messageNotFound
  needTurn c q.priorTurnId
  if let some id := q.runId then
    let run ← needRun c id
    needOpen run
    need (run.answersTurnId ∈ wayBack c q.priorTurnId)
      (.answerElsewhere (turnId := run.answersTurnId) (runId := id))
  return [.yieldTurnAdded {
    conversationId := q.conversationId
    turnId := q.turnId
    priorTurnId := q.priorTurnId
    message := message
    runId := q.runId }]
```

**`mark:name-conversation`** records what the conversation is called. The conversation's **title** is that
name or, where it was given none, the name of its first turn's message.

```lean
def nameConversation (r : Record) (q : MarkNameConversationCommand) : Or (List Payload) := do
  let c := r.conversation
  needBegun c
  if c.name = some q.name then return []
  return [.markConversationNamed {
    conversationId := q.conversationId
    name := q.name }]
```

**`conversation:start-run`** records a run before the model is asked.

```lean
def startRun (r : Record) (q : ConversationStartRunCommand) : Or (List Payload) := do
  let c := r.conversation
  needBegun c
  need (c.runs.hasNone q.runId) (.idTaken (kind := "run") (id := q.runId))
  needTurn c q.answersTurnId
  needTurn c q.shownFromTurnId
  needTurn c q.callsShownFromTurnId
  needShown c q.shownFromTurnId q.answersTurnId
  needShown c q.callsShownFromTurnId q.answersTurnId
  let texts ← q.givenResourceIds.mapM fun id => do
    need (r.madeAs id = some .instructions ∨ r.madeAs id = some .toolDefinitions) (.notAGivenText id)
    r.needContent id (.notAGivenText id)
  return [.conversationRunStarted {
    conversationId := q.conversationId
    runId := q.runId
    answersTurnId := q.answersTurnId
    given := texts
    shownFromTurnId := q.shownFromTurnId
    callsShownFromTurnId := q.callsShownFromTurnId }]
```

**`conversation:call-tools`** records the calls a model made at once, before any of them is run.

```lean
def callTools (r : Record) (q : ConversationCallToolsCommand) : Or (List Payload) := do
  let c := r.conversation
  needBegun c
  let run ← needRun c q.runId
  let made := run.steps.flatMap (·.calls)
  if let some id := (made.map (·.callId) ++ q.calls.map (·.callId)).again then
    throw (.idTaken (kind := "call") (id := id))
  needOpen run
  return [.conversationToolsCalled {
    conversationId := q.conversationId
    runId := q.runId
    said := q.said
    calls := q.calls }]
```

A call's arguments are in no model API's shape. One with a member, at any depth, under a name a credential
goes by, as an [`Instrument`](../definitions/schemas/components/schemas/instrument.ml)'s settings refuse, is
refused by the command's schema at the gateway, and never reaches the Archivist.

**`conversation:return-tool`** records what became of a call, and what the model was told of it.

```lean
def returnTool (r : Record) (q : ConversationReturnToolCommand) : Or (List Payload) := do
  let c := r.conversation
  needBegun c
  let run ← needRun c q.runId
  let made := run.steps.flatMap (·.calls)
  need (made.hasNone q.callId ∨ made.has q.callId fun call => call.result = none)
    (.idTaken (kind := "call") (id := q.callId))
  needOpen run
  need (made.has q.callId) (.callNotFound (callId := q.callId) (runId := q.runId))
  return [.conversationToolReturned {
    conversationId := q.conversationId
    runId := q.runId
    callId := q.callId
    outcome := q.outcome
    told := q.told }]
```

**`conversation:end-run`** records that a run ended without an answer.

```lean
def endRun (r : Record) (q : ConversationEndRunCommand) : Or (List Payload) := do
  let c := r.conversation
  needBegun c
  let run ← needRun c q.runId
  needOpen run
  return [.conversationRunEnded {
    conversationId := q.conversationId
    runId := q.runId
    outcome := q.outcome
    reason := q.reason }]
```

**What is asked, and of what, has these types:**

| Type | Is |
|---|---|
| `Asked` | What somebody asks. `sender` is who, as the transport verified it, and never as the sender wrote it. |
| `Record` | What the record has: `log`, the events of the conversation; `conversation`, what those come to; and `resource`, the state of each resource by its id. |
| `Recorded` | An event to record: whose it is, what it was done with and what it says. Its id, its time and its number are the record's to give. |

**What a rule says in a word:**

| Word | Is |
|---|---|
| `Or a` | `a`, or the refusal of what is asked. |
| `need b why` | Where `b` is not so, the command is refused, and `why` is the refusal. Nothing after it is looked at. |
| `needBegun c` | The conversation needs to have a turn: `.conversationNotFound`. |
| `needTurn c t` | The conversation needs to have the turn `t`: `.turnNotFound t`. Nothing is needed where `t` is absent. |
| `needRun c r` | The run `r` of the conversation, which needs to have it: `.runNotFound r`. |
| `needOpen run` | The run needs to be open: `.runOver run.runId`. |
| `wayBack c t` | The ids of the turns on the way back from the turn `t`: its own, that of the turn it comes after, and so on to where the conversation began. None, where `t` is absent. |
| `needShown c t a` | The turn `t` needs to be on the way back from the turn `a`: `.shownElsewhere t a`. Nothing is needed where `t` is absent. |
| `r.needContent id why` | The resource `id`, at the checksum of its display. Where it is not there, or has none, the command is refused, and `why` is the refusal. |
| `r.madeAs id` | What the resource `id` was made as. Absent where it is not there, or was made as nothing. |
| `l.again` | The first text in `l` that is there once already, before it. Absent where each is there once. |
| `calls.byValue` | The calls, with each number in their arguments written in one way, so that `5` and `5.0` are the same. |

**And these are Lean's own,** beside those [above](#what-each-event-changes):

| Written | Is |
|---|---|
| `let x ← a` | `x` is what `a` comes to. Where that is a refusal, so is what the rule comes to. |
| `if let some x := a then b` | `b`, where `a` is there, as `x`. |
| `l.mapM fun a => b` | What `b` comes to for each `a` of `l`, in order, or the first refusal of those. |
| `x ∈ l` | `x` is in the list `l`. |
| `return l` | The rule comes to `l`, and nothing after it is looked at. |
| `throw why` | The command is refused, and `why` is the refusal. |

**A refusal is one of these,** with the `code` it is answered with, where it has one:

| Refusal | `code` | Message |
|---|---|---|
| `.conversationNotFound` | `not-found` | `Conversation not found` |
| `.runNotFound runId` | `not-found` | `Run <runId> is not in the conversation` |
| `.turnNotFound turnId` | `not-found` | `Turn <turnId> is not in the conversation` |
| `.messageNotFound` | `not-found` | `Resource not found` |
| `.idTaken kind id` | | `Another <kind> is recorded under this id: <id>` |
| `.runOver runId` | | `Run <runId> is over` |
| `.answerElsewhere turnId runId` | | `The turn does not come after turn <turnId>, which run <runId> answers` |
| `.shownElsewhere turnId answersTurnId` | | `Turn <turnId> is not on the way back from turn <answersTurnId>` |
| `.notAGivenText resourceId` | | `Resource <resourceId> holds no text given to a model` |
| `.callNotFound runId callId` | `not-found` | `Run <runId> made no call <callId>` |

**This is so of what is recorded,** and of every conversation that these six commands made in one copy of the
knowledge base, whoever sent them and wherever a crash came between them. It is not said here of a turn that
is uploaded with its message, or of two copies that were merged:

| What is so | Proved as |
|---|---|
| **What is sent again under its id is recorded once,** whatever has been recorded since. A name has no id, and no event says that one was asked for. | `sent_again` |
| **Every event is recorded of whoever asked, with what they said they did it with.** | `recorded_of_who_asks` |
| **A command has one event recorded at most, and that one fits,** so the conversation can still be read. | `recorded_fits` |
| **What is recorded is what was asked,** so a command is known when it is sent again: any but a name. | `recorded_is_asked` |
| **No command is taken for another that was recorded.** Two about one conversation that one event says are the same, but for what each was done with and how a number in it is written. | `one_event_one_command` |
| **A run is given only texts that were made to be given:** instructions, or tool definitions. | `given_were_made_to_be` |
| **Every conversation that commands made can be read:** each of its events fits. | `made_is_read` |
| **A conversation that commands made begins with a turn.** | `begins_with_a_turn` |
| **In a conversation that commands made, an answer comes after its question:** the turn that a run answers is on the way back from the one that is its answer. | `answers_come_after` |
| **In a conversation that commands made, a run is shown only what is on the way back** from the turn it answers. | `shown_from_the_way_back` |

### Vocabulary and profiles

**`frame:add-entity-type`** and **`frame:add-tag-schema`** record the type or the schema in the
vocabulary's stream when that changes the vocabulary, and the reply's `changed` says whether it did.
An entity type the vocabulary holds, or a tag schema equal to the one it holds under the same id,
changes nothing: no event is appended, and so none is published, whoever sent the command and
whatever they did it with. A schema that differs from the one under its id replaces it. Entity types
are compared as text, character for character. Tag schemas are compared as JSON values: the order an
object's members are written in makes no difference, and the order of a list's items does. The
comparison and the append are one step, so when several send the same thing at once, one event is
appended, and one of them is answered that the vocabulary changed.

**`principal:profile`** records what a principal is called in the principal's own stream, unless it is
the name last recorded there. The gateway publishes it, with the name in the principal's token, and with
the principal's DID, not its own, as its `_userId`. One whose `_userId` is no
[`PrincipalDid`](../definitions/schemas/components/schemas/principal_did.ml), the knowledge base's own DID
among them, is dropped, as one with no `_userId` is.

### A job

**A job is told of in the log of its resource,** which for a job that makes a resource is the one it is made
from. The dispatcher decides what is said ([JOBS.md](JOBS.md)), and the Archivist writes it. The Archivist
knows of a job what that log says, and keeps nothing else.

| Event | Says, beside `jobId`, `jobType`, `yields` for a `yield` job, `annotationId` for one about an annotation, and `instrument` |
|---|---|
| `job:assigned` | `attempt`, `holder`, `requester`, `rule` when a rule asked for the job and not its requester, and `askedOf` when it was asked of somebody by name |
| `job:cancel-accepted` | `attempt`, `holder`, `cancelRequestedBy` |
| `job:released` | `attempt`, `holder` |
| `job:completed` | `attempt`, `holder`, `result` when the holder gave one, `made` |
| `job:failed` | `attempt`, `holder`, `error`, `failureClass` when it was judged, `willRetry`, `made` |
| `job:cancelled` | `requester`, `rule` and `askedOf` as they are above, `cancelRequestedBy`, `made`, and `attempt` and `holder`, both or neither: neither when nobody held the job |

An **attempt** is one time that somebody took the job. It is open from its `job:assigned` until a
`job:released`, `job:completed`, `job:failed` or `job:cancelled`, whichever comes first. A
`job:cancel-accepted` leaves it open. `instrument` stands in the payload, as what whoever sent the request
that the event records did it with, because the event's own `userId` is the dispatcher's.

**`job:append`** `{resourceId, jobId, after, event?}` has one of these appended.

- **The event is appended only when the log has `after` of the job's events.** Those are the events of the
  table, and one more once the job has made its resource. With any other number nothing is appended. Without
  an `event` nothing is, whatever the number.
- **It is answered alike either way,** with how the job stands by then: `count`, the number of its events;
  `events`, those of its last attempt, from its `job:assigned` on, or the `job:cancelled` of a job that
  nobody has taken; and `made`. So the dispatcher learns what it did not know, and decides again.
- **`made` is what was made for the job, by the record.** For a `mark` job it is `{annotations}`, how many the
  log has a `mark:added` with the job's `jobId` of that the resource still holds. For a job that makes a
  resource, `{resourceId, resourceName}`. For one that makes a text, `{anchoredText}`, the checksum of the last
  that was added with its `jobId`, whatever became of it since. It is absent when nothing was made of the
  last two, and when the log has no event of the job. On an event that ends an attempt the Archivist puts what it
  is by then, in place of any the command states, but on `job:released`, which has none.
- A resource the Archivist does not hold: `code` `not-found` and message `Resource not found`.

#### What a job is for

| A job that | Annotations | A resource | An anchored text |
|---|---|---|---|
| marks | on its resource | none | none |
| yields a `resource` | on the one it made | one, made from its resource | of the one it made |
| yields an `anchored-text` | none | none | of its resource |

A resource that is made for a job about an annotation names that annotation as the one it was made for, and
one made for a job about none names none.

### Clone tokens

A clone token lets its holder copy one resource for fifteen minutes. It is `clone_` followed by 32
lowercase hex digits, and is kept in memory: a restart forgets every token.

| Command | Does | Refusals | Appends |
|---|---|---|---|
| `yield:clone-token-requested` `{resourceId}` | Issues a token for a resource whose content is in the working tree. Replies `yield:clone-token-generated` `{token, expiresAt, resource}` | `Resource not found`; `Resource content not found`, for a file that is not there. Where that cannot be told, the failure says why | none |
| `yield:clone-resource-requested` `{token}` | Replies `yield:clone-resource-result` `{sourceResource, expiresAt}`. The token stays valid | `Invalid or expired token`; `Token expired`; `Source resource not found` | none |
| `yield:clone-create` | Records the copy as `yield:clone-persist` does, with the source's entity types, then archives the source when `archiveOriginal` is set and it is not archived. Replies `yield:clone-created` `{resourceId}`. The token is spent | Those of `yield:clone-resource-requested`, and those of `yield:clone-persist` | `yield:cloned`, then `mark:archived` when it archives the source |

A copy that is refused spends no token: the same one makes the copy at another place.

Failures are on `yield:clone-token-failed`, `yield:clone-resource-failed` and
`yield:clone-create-failed`.

## Browse

The Archivist answers these reads. Each replies on the channel's `-result`, or on its `-failed` with
`{message}`; one whose answer cannot be sent is answered as a command's is. Requests are answered
concurrently, in no particular order. A resource's annotations are no bus read: their number
follows the document's, and they are read over HTTP (§ The HTTP surface). Nor is a conversation, which
grows without a bound, or a run of one, whose tools may answer at any length.

**Names.** A reply that mentions principals names them from the projection `profiles`: every object of type
`Person` or `Software`, a person or an agent, whose DID has a profile carries that profile's name, as
[`definitions/tables/principals/naming_cases.ml`](../definitions/tables/principals/naming_cases.ml) states. If the projection cannot
be read, the reply names no one. A history (`browse:events-requested`,
`browse:annotation-history-requested`) names each event's `agent` and nothing else: the event is as the
log holds it.

| Request | Answers |
|---|---|
| `browse:resource-requested` `{resourceId}` | `{resource, lastSequence}` from the view, built from the log if there is none: the descriptor, and the sequence number of the resource's last event. A resource with no events fails with `code` `not-found` and message `Resource not found` |
| `browse:resources-requested` `{archived?, entityType?, madeForConversation?, offset?, limit?}` | `{resources, total, offset, limit}`: the descriptors that match, newest `dateCreated` first and by id among equals, from `offset` (0 when absent) for `limit` (50 when absent). `total` counts every match. With `madeForConversation` `false`, the resources that have a `madeAs` are left out, and with `true` the others are |
| `browse:conversations-requested` `{conversationIds?, offset?, limit?}` | `{conversations, total, offset, limit}`: each conversation's title, when its first and its latest turn were recorded, and who has added a turn, each once and in the order of their first. The one with the latest turn is first, and by id among equals, from `offset` (0 when absent) for `limit` (50 when absent). Neither a run nor a name moves a conversation in the list. With `conversationIds`, those alone, and one that has no turn is left out |
| `browse:annotation-requested` `{annotationId, resourceId}` | `{annotation, resource, resolvedResource}`: the annotation, its resource's descriptor, and the descriptor of the resource its body links to, if any. An annotation not in the view fails with `code` `not-found` and message `Annotation not found`, and one asked for on a resource with no view with `code` `not-found` and message `Resource <id> not found in view storage` |
| `browse:annotation-history-requested` `{annotationId, resourceId}` | `{events, total, annotationId, resourceId}`: the resource's events about that annotation, in sequence order. It fails as `browse:annotation-requested` does, for an annotation not in the view and for a resource with no view |
| `browse:events-requested` `{resourceId, type?, userId?, limit?}` | `{events, total, resourceId}`: the resource's events in log order, filtered, then the first `limit`. Each event carries `agent`, its sender as an agent. A resource with no events fails with `code` `not-found` and message `Resource not found`; one whose events the filters leave out is answered with none |
| `browse:entity-types-requested` | `{entityTypes}` from the projection of that name |
| `browse:tag-schemas-requested` | `{tagSchemas}` from the projection of that name |
| `browse:engines-requested` | `{engines}`: the knowledge base's engines; see below |
| `browse:profiles-requested` `{dids?}` | `{profiles}`: each principal asked after, as the `Agent` it is with the `name` that the profiles projection has for it, in the order of the DIDs' bytes. A DID with no profile is left out. At most 500 DIDs are asked at once. Without `dids`, everybody who has a profile |
| `browse:kb-requested` | `{name, domain, gitBranch?}`, the domain and the branch read when asked |
| `browse:directory-requested` `{path, sort?}` | `{path, entries}`: the directories and regular files at a path of the working tree, without names that begin `.`. A file a resource holds, by its storage URI, is `tracked` and carries the resource's id, entity types, annotation count and creator. Sorted by `name` in dictionary order (the default), by `mtime` newest first, or by `annotationCount` highest first. A path outside the root: `path escapes project root`. No such path: `path not found` |

**The engines.** The answer lists each engine once, in the order it first appears: for a `mark`
job of each motivation (`highlighting`, `commenting`, `assessing`, `linking`, `tagging`), for a
`yield` job of each thing one yields that has an engine (`resource`), then for the actors `gatherer`,
`matcher`. An entry is
[`{engine}`](../definitions/schemas/components/schemas/engine_entry.ml): the engine is
`{provider, model}`, with no identity of its own. Who takes which jobs, and with what engine, the dispatcher
says ([JOBS.md](JOBS.md)).

## Enrichment

A published `mark:added` or `mark:body-updated` carries `annotation` beside its payload: the
annotation as the view holds it once the event is applied. An event whose annotation the view does
not hold is published without one. The line in the log is never enriched.

## Facts

**Every appended event is published on the bus,** on the channel named by its type, to the gateway.
A resource's event is published twice: once with no scope, and once scoped to its resource. An
event of any other stream is published once, with no scope. Facts carry no correlation id.

Events are published one at a time, in the order they were appended; the two publishes of one event
go together. A command is answered, and an upload too, once its events are
[on the disk](#the-event-log) and their facts queued: the answer may arrive before the facts are
published, and a subscriber who joins a resource's scope after the answer may still receive them. A
publish that fails, after the transport's own retries, is logged and not tried again: the services
that follow the record read what they missed from the log, by position
([The HTTP surface](#the-http-surface)). The number of events waiting to be published is reported as
a gauge.

## The HTTP surface

The Archivist serves these routes on its port. Every route but `/health` requires `Authorization:
Bearer <token>`: a token of the knowledge base's issuer, for the knowledge base's audience, whose
flat `roles` claim includes `xynolog-service`, as the account of each of the knowledge base's own services
does, and a worker's does not. Every refusal is `401` with body
`{"error":"unauthorized"}` and a `WWW-Authenticate` header: `Bearer error="invalid_token"` when a
token was presented, `Bearer` when none was.

| Route | Answers |
|---|---|
| `GET` `/health` | `200` an [`ArchivistHealth`](../definitions/schemas/archivist/archivist_health.ml), `{"status":"ok","actors":["stower","browser","cloneTokenManager"]}`, its actors in the order the schema lists them. It answers once the Archivist has booted |
| `GET` `/events` | `200` `{"streams":[{"name":…,"lastSequence":n},…]}`: every stream of the log that has an event, of whatever kind, by [its name](#the-event-log), with the sequence number of its last event, in no order. A failed read: `500` `{"error":"stream listing failed"}` |
| `GET` `/events/resources/{resourceId}`, `GET` `/events/vocabulary`, `GET` `/events/principals/{principalDid}` and `GET` `/events/conversations/{conversationId}`, with `?fromSequence=N` | One stream, at `/events/` and its name. `200` `{"events":[…],"lastSequence":n}`: the stream's stored events from sequence `N` on, in log order, at most the operation's `x-xynolog-limits.maxEvents` of them, and the sequence number of the stream's last event (0 for a stream with none). A reader that wants more asks again from the sequence after the last event it was given, until it has the last. A stream that is not there has no events. Only the files that hold events from `N` on are read. A DID is one segment, percent-encoded once, so the `%` of its own escapes is sent as `%25`. `N` must be an integer of at least 1, in decimal digits, and the id one of its kind: `400` `{"error":"<id> path segment and integer fromSequence >= 1 are required"}`, where `<id>` is `resourceId`, `principalDid` or `conversationId`, or for the vocabulary `{"error":"integer fromSequence >= 1 is required"}`. A failed read: `500` `{"error":"event read failed"}` |
| `GET` `/resources/{id}/content`, with `?checksum=` | `200` with the bytes streamed of the representation `checksum` names (the display, where another has the same one) or, with no `checksum`, of the one the read's `Accept` prefers, as [TRANSPORT-HTTP.md § Which representation is answered](./TRANSPORT-HTTP.md#which-representation-is-answered) says and [`accept_cases.ml`](../definitions/tables/archivist/accept_cases.ml) (`definitions/tables/archivist/accept_cases.ml`) shows: the file's, as it is when it is opened, whatever checksum and size are recorded. `Content-Type` is the media type recorded for it, `Content-Location` is `?checksum=` and the checksum recorded for it, and `Content-Length` is how many bytes the answer carries. With no `checksum`, `Vary` is `Accept`. Where that `Accept` prefers the description, `200` with it: `Content-Type: application/ld+json; charset=utf-8`, no `Content-Location`, and `{resource, annotations}` from the view, built from the log if there is none, principals named. With a `Range`, `206` with that range of them, `416` `{"error":"Range not satisfiable: the representation holds <length> bytes"}`, or the whole, as [TRANSPORT-HTTP.md § A range of a resource's bytes](./TRANSPORT-HTTP.md#a-range-of-a-resources-bytes) says; only the range is read from the file. A file missing from the tree, or a view that can be read neither from its file nor from the log: `500` `{"error":"content read failed"}`, and the reason is logged. No view: `404` `{"error":"Resource not found: <id>","code":"resource"}`. A view with no display, or one with no storage URI, and an `Accept` that does not name the description: `404` `{"error":"Resource representation not found: no storageUri for <id>","code":"representation"}`. A `checksum` no representation of the resource has, one that is no checksum or is empty among them: `404` `{"error":"Resource representation not found: <id> holds none with checksum <checksum>","code":"representation"}`. An `Accept` that allows nothing the resource has: `406`, with the `code` that section says, in `{"error":"Not acceptable: no anchored text of <id> has been read from its present content","code":"not-yet"}` or `{"error":"Not acceptable: <id> holds no representation of a media type that Accept allows","code":"no-such-type"}` |
| `GET` `/resources/{id}/annotations` | `200`, `Content-Type: application/json`: `{annotations, total}` in the view's order, principals named. No view, or an id that is not one: `404` `{"error":"Resource not found"}` |
| `POST` `/resources` | Stores content and records it; see below |
| `POST` `/resources/{id}/representations` | Stores a file and adds it to the resource; see below |
| `GET` `/conversations/{conversationId}` | `200` a [`Conversation`](../definitions/schemas/components/schemas/conversation.ml): its title, its turns, and its runs with how each stands, principals named. No words of a message and no tool call. One that has no turn, or an id that is not one: `404` `{"error":"Conversation not found"}` |
| `GET` `/conversations/{conversationId}/runs/{runId}` | `200` a [`ConversationRunDetail`](../definitions/schemas/components/schemas/conversation_run_detail.ml): the run, with what it called and what each call came to, principals named. No such conversation: `404` `{"error":"Conversation not found"}`. No such run: `404` `{"error":"Run not found"}` |
| `PUT` `/conversations/{conversationId}/turns/{turnId}` | Stores a message and adds its turn; see below |
| `POST` `/given-texts` | Stores a text given to a model; see below |

A body larger than its operation's `x-xynolog-limits.maxBodyBytes` in the
[API](../definitions/archivist/openapi.ml) is `413`: refused unread when its `Content-Length`
says so, and otherwise once more than that has arrived.

Any other request is `404` with no body.

**`POST /resources`** takes `multipart/form-data` with a `file` part, which is the resource's display,
and the fields of a
[`ResourceUpload`](../definitions/schemas/components/schemas/resource_upload.ml). It may carry
further files of the resource, each a `representation` part, with `representationFields` a JSON list
of [`RepresentationFields`](../definitions/schemas/components/schemas/representation_fields.ml): the
first describes the first part, and so on. On this route and the next, a file's part is one with a
`filename`. Neither that name nor the part's own `Content-Type` is read: the fields say where the file
goes and what it is. The parts come in any order, beyond that of the `representation` parts among
themselves.

1. The `Xynolog-Principal` header names who the resource is attributed to; without it: `400`
   `{"error":"Xynolog-Principal is required: the record attributes every resource to someone"}`.
2. The `Idempotency-Key` header names the upload, the same on every attempt at it. Without it,
   or with one that is not visible ASCII, or of a length outside the header's `minLength` and
   `maxLength` in the [API](../definitions/archivist/openapi.ml): `400`, whose `error` names
   `Idempotency-Key`.
3. A body that is not multipart: `400` `{"error":"The body is not multipart/form-data"}`. Fields
   the schema refuses: `400` with the schema's reasons. A `format` whose media type is not one
   Xynolog knows: `400` `{"error":"Unsupported media type: <type>"}`. One that is an anchored text's:
   `400` `{"error":"This media type is an anchored text's: <type>"}`. A `storageUri` that
   [The working tree](#the-working-tree) refuses: `400` `{"error":"<the refusal>"}`. `entityTypes`
   must be a JSON list of names, `originatedFrom` a JSON
   [`ResourceOrigin`](../definitions/schemas/components/schemas/resource_origin.ml), and `instrument`
   a JSON list of [`Instrument`](../definitions/schemas/components/schemas/instrument.ml), never
   empty: for one that is not, `400`, whose `error` names the field. For an `instrument` with a
   setting its schema refuses it names the setting too, and never the setting's value. With a
   `cloneToken`, `entityTypes` and `originatedFrom` are not read, nor are `language` and the
   generation fields; `instrument` is, and says what the copy was made with. `representationFields`
   that are not such a list, or are not as many as the `representation` parts: `400`, whose `error`
   names the field. A further file
   that step 3 of the next section refuses: `400`, as there, for the whole upload, so a bad
   `instrument` of its own is named and not only `representationFields`. A `format` that
   [no `Content-Type` carries](#resources): `400`, whose `error` names the field.
4. **The key names the resource.** Its id is the first 32 hex digits of the SHA-256 of the JSON
   array `[principal, key]`, so the same key from two principals names two resources. An upload
   for a resource already being recorded waits for it. **For an upload for a job, the job names it,**
   as it does [for `yield:create`](#resources), whatever its key. A resource whose stream holds events was
   made by an upload with this key, or for this job, and its display is neither stored nor recorded again,
   nor refused for its place, whatever is there by now. The answer is the first of these that fits:
   - `422` `{"error":"This Idempotency-Key names a resource recorded from other fields or other bytes"}`
     when it is a copy's key and this upload has no clone token, or a new resource's and it has one.
   - The refusal of its job, as in step 5.
   - `200` `{"resourceId":"<id>"}` when this upload would record what the event that made it
     holds: the same fields, [the same `instrument`](#what-it-was-done-with) among them, and the
     same bytes of the display. A copy is held to the parent and entity types it was recorded with,
     since its clone token was spent in making it.
   - `422` otherwise, as above, or for a job with `yield:create`'s refusal of another resource for it
     ([Resources](#resources)).

   The Archivist remembers a key for as long as the resource it made, across restarts, and
   remembers nothing else of it. Before that `200`, a link that is missing is recorded, and the upload's further files go through steps
   6, 7 and 9. One the resource holds is not added again, and one it lacks is, as when a crash came before
   its record. One whose place has been taken since refuses the repeat, `409`, and the resource stays
   as it was.
5. **What the record would refuse is refused before any file is stored,** and before any place is looked
   at. For a job, by [what a write for a job is held to](#attribution), with `yield:create`'s refusal:
   `412` for a job or an attempt that the principal does not hold, the third, fourth and fifth there, and
   `400` for the others. `404` `{"error":"Resource not found"}` for a source annotation of a resource
   the Archivist does not hold. `500`, with the refusal, for a `cloneToken` that `yield:clone-create`
   refuses ([Clone tokens](#clone-tokens)). A file stored for nothing would keep
   its place from others.
6. **No file of an upload replaces one.** The display is refused as an added file is for its place
   (step 5 of the next section), and then each further file, in the order of the parts, as an added one
   is (steps 4 and 5 there): `409`, for the whole upload, before anything is stored or recorded. The
   resource will hold the display's bytes and each earlier further file's, so a further file with the
   same bytes is not refused for its place, and nothing is stored or recorded for it. Any other is
   refused, `409`, when the display, or an earlier further file that is to be stored, goes to its place,
   to a place inside it, or to one it is inside of, [by whatever name](#the-working-tree): `file://a` and
   `file://a/b.png` cannot both be files. A place that the disk cannot look at, as one whose name is too
   long in a directory that is there, may be refused here already, `500`, before the files after it are
   looked at.
7. **Every file is stored before anything is recorded,** each at its place. One that cannot be stored,
   as one whose name is too long, refuses the whole upload, `500`, and so does one whose place has been
   taken since step 6, `409`. When an upload that brings further files, makes a copy or is for a job is refused here,
   or in step 8 before its resource is recorded, the files it stored, its display among them, are taken
   out of the working tree again, though not the directories made for them ([Known defects](#known-defects)).
   A place that has other bytes by then has somebody's own file, which stays.
8. With a `cloneToken`, the copy is recorded as `yield:clone-create` does. Otherwise the resource is
   recorded as `yield:create` does, with the principal as the sender, its link among it. Either is
   recorded under the id of step 4; on the bus, one that is for no job mints a fresh one. A job that is
   refused only now is answered as in step 5.
9. Each further file is staged and recorded, in the order of the parts, by the principal, as the next
   section records one. One whose record is refused leaves the resource without it
   ([Known defects](#known-defects)).
10. `200` `{"resourceId":"<id>"}`. Bytes that cannot be stored, or a record that is refused: `500`
    `{"error":"<the refusal>"}`. For a file that cannot be stored, the refusal has its `storageUri`.

**`POST /resources/{id}/representations`** adds a file to a resource as one of its representations. It
takes `multipart/form-data` with a `file` part and the fields of a
[`RepresentationUpload`](../definitions/schemas/components/schemas/representation_upload.ml), or, where
its `rel` is `anchored-text`, of an
[`AnchoredTextUpload`](../definitions/schemas/components/schemas/anchored_text_upload.ml).

1. `Xynolog-Principal` and `Idempotency-Key` are required as for `POST /resources`, and refused as
   there. The Archivist adds for any principal it is sent, and keeps nothing of the key: what makes
   an addition safe to send again is step 4.
2. No view of the resource, or an id that is not one: `404` `{"error":"Resource not found"}`.
3. A body that is not multipart, fields the schema refuses (those of the shape `rel` says they are, a
   refusal naming the field), an `instrument` that is not what it must be, and a `format` whose media
   type is not one Xynolog knows: `400`, each as for `POST /resources`. The schema refuses a `rel` of `display`: a
   resource has one, which it was created with. A `rel` of `anchored-text` has fields of its own, and
   goes on as is said of one below. The `format` of an anchored text with any other `rel`: `400`
   `{"error":"This media type is an anchored text's: <type>"}`.
   A `storageUri` that [The working tree](#the-working-tree) refuses: `400`
   `{"error":"<the refusal>"}`. A `format` that no `Content-Type` carries: `400`, as
   for `POST /resources`.
4. **A resource holds the same bytes once.** One of the resource's representations, the display among
   them, has the file's checksum: `200` with that representation, and nothing is stored or recorded.
   Its `rel`, `storageUri` and `instrument` are the ones it has, whatever this upload said.
5. **An addition replaces no file.** It is refused, `409`
   `{"error":"Another file is at this storage URI: <uri>"}`, when:
   - the storage-uri index has an entry for the place, [by whatever name](#the-working-tree), of
     another resource or of this one, and whether or not a file is still there;
   - something is at the place that is not a file of these bytes: a file of other bytes, a directory,
     a link to nothing;
   - a file, or a link to nothing, is where one of the place's directories would be.

   When it is an empty file that is there, and no resource holds the place, the message is
   `An empty file is at this storage URI: <uri>`. Whoever made it may be about to fill it, or an
   Archivist that failed or ended as it stored a file there [left it](#known-defects): nothing tells
   which, so it is for a person to take away.

   Nor is what comes to be there while the file is being stored replaced: the upload is refused, `409`,
   unless that is a file of these bytes. A file of these bytes at a place with no entry by whatever name
   is taken into the record: an upload cut short by a crash left it, or somebody put it in the working
   tree.
6. The file is stored at `storageUri` and staged, and `yield:representation-added` is recorded, with
   the principal as its sender and the upload's `instrument`. Its `representation` is `mediaType`
   (the `format`), `checksum`, `byteSize`, `rel`, `language` when given, and `storageUri`.
7. `200` `{"representation":…}`: the representation as the view holds it, `instrument` and all.
   Bytes that cannot be stored, or a record that is refused: `500` `{"error":"<the refusal>"}`. For a
   file that cannot be stored, the refusal has its `storageUri`.

Files are added to one resource one at a time, in the order they arrive, so two uploads of the same
bytes at once record one representation.

**An anchored text** is added by the same route, with the fields of an
[`AnchoredTextFields`](../definitions/schemas/components/schemas/anchored_text_fields.ml). It is the
text of a content of the resource's display, with the place of each word, or a decline saying why there is
none. Each content the display has had has at most one, and the resource shows
[its present content's](#what-each-event-changes). There is one only where the display's text is
derived. A display whose bytes are its text, as Markdown's are, has none. Whoever may add a file may add
one, for a job or not. After steps 1 to 3 above, whose schema refuses a `storageUri`:

1. **One for a job is held to [what a write for a job is](#attribution),** against the log of this resource,
   in the same order. One of `jobId` and `attempt` alone: `400` `{"error":"A text for a job names both
   \`jobId\` and \`attempt\`"}`. A job the log holds no `job:assigned` of, and that did not make the
   resource: `412` `{"error":"The log of <resourceId> holds no assignment of job <id>, and the job did not
   make it"}`. One that somebody else holds: `412` `{"error":"Job <id>'s recorded holder is <did>, not
   <did>"}`. An attempt that is not the job's last, or is over: `412` `{"error":"Attempt <n> of job <id> is not
   open"}`. One that is not for the text of this resource: `400` `{"error":"Job <id> does not ask for the text
   of <resourceId>"}`. This comes first, so that a holder is told that a job is theirs no more before they are
   told anything of the resource's text.
2. Bytes that do not unpack: `400` `{"error":"The file is not an anchored text: <why>"}`. What unpacks, and
   to what, is in
   [`definitions/tables/text/unpack_cases.ml`](../definitions/tables/text/unpack_cases.ml).
3. The `textSource` of the display's media type, in the
   [media-type table](../definitions/tables/media_types/registry.ml), is not `derived`, or the resource
   has no display: `400` `{"error":"This resource's text is not derived: <the display's media type, or no display>"}`.
4. `contentChecksum` names no content the display has had: it is neither the display's checksum nor one
   that a `yield:created`, `yield:cloned`, `yield:updated` or added display of the resource's stream
   gave it: `400` `{"error":"This text was read from content the resource never had"}`. A text that was read
   while the resource was given new content is taken, as that of the content it was read from.
5. **It is the one that content has:** the same bytes and `language`, from the same principal with
   [the same `instrument`](#what-it-was-done-with). Its file is put right if it is not those
   bytes, nothing is recorded, and the answer, once the file is [on the disk](#the-working-tree), is `200`
   with that representation. `replaces` is not read, so an upload may be sent again.
6. **It takes the place of the one it names.** `replaces` is not the checksum of the anchored text that
   content has, or is there where it has none, or is not there where it has one: `409`
   `{"error":"This content has another anchored text: <its checksum, or none>"}`. So a text that took long
   to read does not write over one that was added meanwhile. Nothing is stored. The text of another
   content is never in the way, and never written over. No other refusal of an anchored text is a `409`,
   so its sender knows this one by its status.
7. One for a job is checked once more, as in step 1, since its place may have a file already. Then the file
   is stored at [its place](#the-working-tree) and staged, and `yield:representation-added` is
   recorded, with the principal as its sender, the upload's `instrument`, and the `jobId` of the job it is
   for, when it is for one. Its `representation` is
   `mediaType` (the `format`), `checksum`, `byteSize`, `rel`, `contentChecksum`, `language` when given,
   `storageUri`, and `conformsTo`, the `$id` of the schema the bytes are. That is so for the bytes that
   content has already too, where anything else step 5 compares is not the same.
8. `200` and `500` as above. A text the resource does not show is answered as its view would hold it.

The one that was there is a version: the log says what it was, and git has its file where it was
committed. New content for the display writes over none: the old one's text keeps its file, and is shown
again if that content comes back. Until then no read finds a text the resource does not show, by its
checksum or without one.

**`PUT /conversations/{conversationId}/turns/{turnId}`** makes a message and adds it to the conversation as
a turn. It takes `multipart/form-data` with a `file` part and the fields of a
[`MessageUpload`](../definitions/schemas/components/schemas/message_upload.ml), and no `Idempotency-Key`:
the two ids are the upload's name.

1. `Xynolog-Principal` is required, and a body that is not multipart, fields the schema refuses, an
   `instrument` that is not what it must be and a `format` whose media type is not one Xynolog knows, or
   is an anchored text's, are refused, each as for `POST /resources`. An id of the path that is not one:
   `400` `{"error":"<conversationId or turnId> is not an id"}`.
   A `format` that no `Content-Type` carries: `400`, as for `POST /resources`.
2. **The conversation has a turn under this id.** When the same principal sent it with the same fields and
   the same bytes, its file is put right if it is not those bytes, nothing is recorded, and the answer,
   once the file is [on the disk](#the-working-tree), is `200` `{"resourceId":"<id>"}`. Its `instrument` is
   not compared. Any other upload: `422`
   `{"error":"Another turn is recorded under this id: <turnId>"}`, and the file is left as it is. An upload
   is held to the message in the same way where the message was recorded and its turn was not, as when a
   crash came between them.
3. A turn that `yield:add-turn` would refuse for the turn it comes after or for its run
   ([Conversations](#conversations)): `409` `{"error":"<the refusal>"}`. Nothing is stored.
4. The message is stored at [its place](#the-working-tree) and staged. Its resource is recorded, unless it
   is already, by a `yield:created` with the upload's `name` and `format`, no entity types, `isDraft`
   `false` and `madeAs` `message`. The turn is recorded by a `yield:turn-added`. The principal is the sender
   of both, and both have the upload's `instrument`.
5. `200` `{"resourceId":"<id>"}`. Bytes that cannot be stored, or a record that is refused: `500`
   `{"error":"<the refusal>"}`.

A message recorded without its turn is in no conversation until it is sent again. It says that it is a
message all the same.

**`POST /given-texts`** keeps a text a model is given. It takes `multipart/form-data` with a `file`
part and the fields of a [`GivenTextUpload`](../definitions/schemas/components/schemas/given_text_upload.ml),
and no `Idempotency-Key`: the text is the upload's name.

1. `Xynolog-Principal` is required, and a body that is not multipart and fields the schema refuses are
   refused, each as for `POST /resources`. A text that is empty or not UTF-8: `400` `{"error":"The text is
   empty, or is not UTF-8"}`. Tool definitions that are not JSON: `400` `{"error":"The tool definitions are not
   JSON"}`.
2. Instructions are kept byte for byte, and tool definitions as canonical JSON, whichever way they were
   spelled. The checksum of what is kept names the resource and its file.
3. The knowledge base holds the text already, whoever sent it: its file is put right if it is not those
   bytes, nothing is recorded, and the answer, once the file is [on the disk](#the-working-tree), is `200`
   with that resource. Where it was made as the other kind: `422`
   `{"error":"This text is recorded as another kind: <madeAs>"}`.
4. Otherwise the text is stored at its place and staged, and its resource recorded by a `yield:created` with
   the principal as its sender, the name and media type
   [the table](../definitions/tables/archivist/conversation_file_cases.ml) gives its kind, no entity types,
   `isDraft` `false`, and `madeAs`.
5. `200` `{"resourceId":"<id>"}`, or `500` as above.

**A refused upload never takes out a file that another resource holds,** whatever name of its place
each was sent to. So while an upload that brings further files, makes a copy or is for a job is at work,
nothing else that takes a file into the record is: no other upload, on any route, and no `yield:create`,
`yield:update`, `yield:clone-persist` or `yield:clone-create`. It is at work from before step 6 of `POST /resources`
until step 8 is done; one sent again, until its further files, if it brings any, are stored; and one that
is refused, until the files it stored are taken out. It waits for all that are taking a file into the
record then, an upload that is still recording its further files among them, and those that come after it
wait for it.
With no such upload at work or waiting, none of them waits on this account.

An upload whose whole body has arrived, on any route, is seen to its end though its caller goes
away before the answer: it is stored and recorded as if the caller had waited.

## Boot and shutdown

The Archivist boots in this order, and a failure at any step ends the process with status 1:

1. Read and validate the configuration document.
2. Read the project file ([Configuration](#configuration)).
3. Refuse to start without a `site.domain`, and refuse to start on a tree with a **misplaced event
   file**: one [named as a stream's files are](#the-event-log), anywhere in the knowledge base's
   folder, in a directory that is no stream's. A resource's stream is in the directory of its id,
   under the id's shard, a conversation's likewise, and a principal's in that of the DID its first
   event has as its `userId`. Such events would be in no view and in no read, and nothing else would
   say so. That holds of a kind of stream this Archivist does not know, too. Outside the folder a
   file may have any name: nothing is looked for there. Nothing has been written, no one has been
   asked anything, and `skipRebuild` changes none of it. Each refusal of the Archivist's own here,
   and at steps 5 and 6, is written in the boot-refusals table's line, in the words
   `definitions/tables/archivist/messages.ml` states under `boot`.
4. Sign in: its own account's token at the issuer, which is its bearer on the bus; the gateway
   names it by that account, as an agent, and answers its DID at `GET /api/users/me`. The token is
   renewed before it expires. It signs in once, and gives up when the gateway does not answer,
   saying which address did not; starting it again is left to whatever supervises it.
5. **Ask the gateway which knowledge base it serves:** the `resource` of its protected-resource
   metadata (`GET /.well-known/oauth-protected-resource`, public), the audience of every token it
   admits. Where it is not the tree's (`https://<domain>` with each `:` written `/`), refuse to
   start, naming the gateway, what it serves, and the tree with its DID; where the gateway does not
   answer it, refuse saying so. Nothing of the tree has been touched: no view rebuilt, no command
   taken. A tree beside another knowledge base's issuer, account and gateway would otherwise have
   that knowledge base's commands written into its log.
6. Ask staging whether it can work ([Staging](#staging)).
7. **Flush the log, and rebuild the views from it.** What is found of the log is flushed first, with
   its directories and the root, since the process before this one may have ended between a write and
   its flush. The views are rebuilt unless `skipRebuild` is set. They are never flushed, so after a
   machine has stopped without warning the ones found may be behind the log, and only a rebuild puts
   that right. To rebuild, replay the vocabulary's stream and every principal's into the three
   projections, each begun empty; then, with the storage-uri index begun empty, for every resource's
   stream, build the view from its events and write it, and give the index an entry for the path of
   each file the resource holds: each of the view's representations, and the anchored text of each
   content it had before. A stream that fails is logged and skipped, and the rest are
   rebuilt. The view its resource has is kept, and the index has an entry for the path of each of that
   view's representations, unless another resource, whose stream was read, has the place. A directory of
   the log that is not a stream is noted and passed over: step 3 has seen that it holds no event file.
   Then **reap:** delete every view whose resource has no stream. When the view files cannot be listed,
   none is deleted, which is logged, and the Archivist starts.
8. **Seed the vocabulary:** for each default entity type the vocabulary's stream has not recorded,
   in the order [`definitions/tables/archivist/default_entity_types.ml`](../definitions/tables/archivist/default_entity_types.ml)
   lists them, add it, as the knowledge base itself (`did:web:<domain>`).
9. Subscribe to its channels on the bus, publish its facts, the seeded vocabulary's first, and
   serve its HTTP surface.

On `SIGTERM` or `SIGINT` it closes its HTTP surface, sees the uploads that have arrived whole to their
end, stages everything pending, and exits with status 0. An upload still arriving delays that, and a
command in hand may be lost ([Known defects](#known-defects)).

## Telemetry

The Archivist exports as `xynolog-archivist`, under the resource the table's
`resource` rows list for it: its name, its version, and `xynolog.kb`, the DID
of the knowledge base its committed project file's `site.domain` names. Its spans and metrics are the rows
[`definitions/tables/service_telemetry/telemetry.ml`](../definitions/tables/service_telemetry/telemetry.ml)
lists for it, and those
[`definitions/tables/sdk_telemetry/telemetry.ml`](../definitions/tables/sdk_telemetry/telemetry.ml) lists for
the transport it reaches the bus through. Its own:

| Signal | Name | Meaning |
|---|---|---|
| Span | `bus.recv:<channel>`, `bus.emit:<channel>` | One frame received from or sent to the gateway. A reply is in the trace of the request it answers |
| Gauge | `xynolog.archivist.fact_pump.depth` | Events appended and not yet published |
| Histogram | `xynolog.git.duration` | How long each git command took, by `git.command` |
| Counter | `xynolog.git.staging.failures` | Staging degradations, by `reason`: `index-lock` or `other` |

## Known defects

What follows is behaviour as it is, and none of it is a rule of the protocol. A conforming
implementation need not reproduce any of it.

**Appending**

- When the views cannot be changed after the line is written, or the annotation cannot be attached,
  the command is answered as failed. The event stays in the log, and is not published. Where it is the
  views that could not be changed, it is not staged either until another event is written to its file.
  A view that was held may count later events without it until the next rebuild. A resource whose
  first event it was may have no view file until its next event or a rebuild: till then it is answered
  from the log when it is asked for by its id, and is in no list of resources. Until the next rebuild
  the storage-uri index may have no entry for the event's file, so that another resource may be given
  its place. An upload sent again is answered `200` all the same, and what was to follow the event is
  not done: the resource a copy was made of is not archived nor its clone token spent.
- `mark:delete` does not check that the annotation exists.
- `yield:create` and `yield:clone-persist` record the size the command states, not the size of the
  file. `yield:update` records the command's checksum and size after checking the checksum, and an
  update with no size removes the size recorded.
- `mark:commit` records the annotations before the one it refuses, and replies failed.
- A command on the bus that is in hand when the Archivist is told to stop, or waits for an upload then,
  may be neither recorded nor answered.
- An event recorded just before the Archivist exits may never be published. Who follows the record
  reads it from the log.
- When a flush has failed and what was written cannot be taken back either, the system may still have it
  in its memory. An Archivist started again then reads those events as recorded, and may answer the
  command so when it is sent again, but a restart of the machine may lose them.
- On a Mac, a power cut may take events that were answered. The knowledge base is a folder of the Mac's,
  shared into the Archivist's container, and a flush there is answered sooner than the Mac's drive can
  have written: in 0.04 ms, where making the drive write took 3 ms, on the one Mac and the one container
  runtime measured, Apple's `container`.

**Views and projections**

- The log may have two resources at one storage URI, as when the index had no entry for the first one's
  file (above). The one the index names after a rebuild is the one whose stream is read last. When that
  one leaves the place, the index has no entry for it until the next rebuild, though the other still
  has it.

**The working tree and staging**

- When the flush of a file that was in the working tree already fails, as of one that a `yield:create`
  names, the upload or the command is refused. Sent again, it may be recorded though the disk does not
  have the file: the system may say of the second flush that all is well, and the Archivist does not
  write anew a file that it did not store.
- A file that is sent alone, added with `POST /resources/{id}/representations` or as the display of a
  new resource that is no copy and for no job, stays in the working tree when it is stored and its
  record then fails, as when the disk fills. So do all the files of an upload that a crash cuts short before its
  resource is recorded. The same upload sent again records them, unless a place is taken by then, or it
  makes a copy, whose token is forgotten when the Archivist starts again ([Clone
  tokens](#clone-tokens)). Other bytes are refused at such a place until somebody takes the file away, but
  for an anchored text's, which the next text of its content is written over.
- An anchored text is written over by a newer one of its content before the event that says so. When the
  Archivist ends between the two, or the event is refused, the file has the new text and the record
  names the old one, until the next text of that content is added. A read by the old checksum is
  answered with the new bytes meanwhile, as is one that comes in that moment of any such upload. A
  reader that must be sure hashes what it reads.
- A further file whose record is refused once the resource is recorded, as when the disk fills, is
  answered `500`, and the resource stays without it and those after it, which stay in the working
  tree. The same upload sent again under its key adds them, unless the place of one is taken by then.
- A place's names are told by how they are written and by the links its path goes through. A place with
  a second name of another kind, as in a directory mounted at two places in the tree, is taken for two.
  So a file may be taken into the record by such a name at a place where another resource holds one,
  when that one is gone or has the same bytes. So may one at a place whose file a resource holds by
  links that lead through a path too long for the disk.
- What somebody saves at a place just as a file is stored there is lost, when it comes between the
  Archivist's look at its own empty file and the renaming onto it, which follows at once. So is what a
  program writes to that empty file later, when it had opened it before the renaming. And so is what is
  saved at the place of a refused upload's file between the look at that file and its removal. When the
  renaming fails, the Archivist looks at its empty file again and, where that is still there, and empty,
  takes it away if it can: what is saved there between that look and the removal is lost too, and so is
  what a program that had opened the file writes to it later.
- An Archivist that ends, by a power cut or otherwise, as it stores a file may leave the temporary file,
  under its hidden name, which nothing takes away. When it ends just before the renaming, it leaves the
  empty file too, where one was made, which bars its place until somebody takes it away.
- When the renaming fails and the Archivist cannot take its empty file away either, the file stays,
  though the Archivist runs on. The upload it was made for is answered `500`, and any that brings bytes
  to that place later `409`, until somebody takes the file away.
- A name that some system keeps for itself, as Windows does `con` and `aux`, is not refused in a storage
  URI. A knowledge base that holds one cannot be checked out there.
- A refused upload leaves the directories it made for its files.
- A content file that git refused is not staged once it is put right: only when content is next
  recorded at its place.
- A stop waits for a request that is still arriving, and for an answer that is still being read, for as
  long as the caller takes.
- The upload is held in memory whole before it is written. No size is refused, nor any number of files,
  and telling the places of an upload's files apart takes some 300 bytes for each directory on the way
  to one. What waits for an upload that brings further files, makes a copy or is for a job waits for
  as long as that upload takes to store its files.
- Asking git whether the tree is a checkout, and which branch it is on, does not wait for the git
  command in progress.
- A batch that failed on a locked index and was queued again after the driver was told to stop is
  not staged.

**Browse and the HTTP surface**

- `browse:directory-requested` fails a path that is not there with its message alone, and no `code`.
- `browse:events-requested` reads a `limit` of 0 as no limit, and its `total` counts after the
  limit.
- A history cannot be read for an annotation that has been removed.

**Clone tokens**

- A token never presented is never forgotten until a restart.
