# SDK conformance suite

A black-box suite for the SDKs. Each SDK is put through one corpus of cases
against a real gateway, and must do on the wire, and report to its caller,
what every other SDK does. The corpus is data: a case is a JSON file, the
same file for every language, which the compiler prints from its value in
[`../../definitions/corpus/sdk`](../../definitions/corpus/sdk) (`make generate`).
What differs per language is a **driver**, a small program that turns the
suite's operations into calls on that SDK's public API and writes back what
happened.

The suite imports nothing from an SDK. What names one is its entry in `sdks`
in the run's [implementations file](../README.md#implementation-manifest):
how each of the SDK's drivers is started.

| Layer | Holds an SDK to | Cases |
|---|---|---|
| wire | the transport: the stream, emits, requests, content, the gateway's own operations | [definitions/corpus/sdk/wire/](../../definitions/corpus/sdk/wire/) |
| live | the client's live queries and their cache: what an observer is given, and what each observation costs on the wire ([CACHE-SEMANTICS](../../contract/CACHE-SEMANTICS.md)); the jobs it follows; what adding to the vocabulary gives its caller ([FRAME](../../contract/flows/FRAME.md)); and how it reads a resource's anchored text ([W3C-SELECTORS](../../contract/W3C-SELECTORS.md#the-anchored-text-of-a-resource)) | [definitions/corpus/sdk/live/](../../definitions/corpus/sdk/live/) |

The suite runs on the OCaml harness: [ocaml/sdk](../ocaml/sdk/sdk_suite.ml)
puts every SDK through both layers.

An SDK has a driver per layer it implements. The live layer has two tiers,
and an SDK's line says which it is held to: `fleet`, the cases every SDK with
a live layer passes, or `parity`, those and the rest of the contract. Each
case states its tier, and the suite runs an SDK through the cases of the
tier it is held to.

## What every case holds a client to

A case states a scenario. Whatever the scenario, the runner
([harness/sdk_case.ml](../ocaml/harness/sdk_case.ml)) also fails a client
that:

- sends a request the spec does not declare, a JSON body the declared
  operation does not accept, or without a header the operation requires, or
  with one its schema does not accept, or with a query that says something the
  operation does not declare, says a thing twice, or says a value its schema
  does not accept. A live case does not read the requests that open the
  client's stream for this;
- sends anything the case does not account for: the requests on the wire are
  a transcript, read in order, and a request with no step of its own is a
  failure;
- delivers, on a channel the case listens to, anything other than the events
  the gateway sent it there, once each, in order, unchanged. The proxy reads
  every stream as the gateway wrote it, so what a driver says it delivered is
  held to what it was sent, not believed;
- delivers a frame in another trace than the one [`contract/EVENT-BUS.md` §
  Trace context on a relayed frame](../../contract/EVENT-BUS.md) gives it. A
  frame sent in a trace (its payload's trace field,
  `definitions/tables/bus/registry.ml` `trace`) is delivered in that trace. A
  frame sent in no trace is delivered in none, where the client runs with no
  tracer or with one whose sampler drops every span (`telemetry`, below); where
  its tracer records every span, it is delivered sampled, in the context of the
  `bus.recv:{channel}` span with no parent that the client exported;
- sends an emit made in a span (`continuing`) with a `traceparent` that is
  not that span's trace, or that names no span, or whose sampled flag is not
  its tracer's: sampled when the tracer records every span, unsampled when
  its sampler drops every span;
- reports a failure with no code, or with one
  [`definitions/tables/errors/codes.ml`](../../definitions/tables/errors/codes.ml) does
  not list;
- reports anything on its error stream that the case does not expect;
- settles an operation twice.

The two layers read the wire differently. A wire case reads it as a
transcript: every request, in order. A live case reads what the live contract
means on it: each request the client makes of a service, in order and none
unaccounted, and the scopes its stream has come to name. How often the client
reopened its stream to get there is the wire layer's to judge.

A conforming client passes every case every time: steps wait for what they
expect and never compare how long it took. A client that does something
extra — a request too many, a credential sent again — fails when the extra
lands inside the case; a `quiet` step gives it the time to land.

## The backend

The gateway is the real one, on each signal plane, with the suite's issuer,
stand-in Archivist and broker around it (the same world the
[gateway suite](../ocaml/gateway/README.md) runs). Two things stand between it and
the client:

- the **client proxy** ([harness/client_proxy.ml](../ocaml/harness/client_proxy.ml)):
  the client is pointed at it instead of the gateway. It records every
  request and every event each stream carried, and can end the client's
  connections, refuse new ones, keep a request waiting, answer one itself
  as the case scripted, close one unanswered, pass one on and
  keep the gateway's answer from the client, and pass a stream on a byte at
  a time;
- a **participant**: a software agent the suite plays in place of the
  services and of a worker, which listens for requests and emits what a case
  tells it to.

The proxy answers in the gateway's place in one directive only, `refuse`, and
the suite holds what it is told to say to the response the spec declares
before it says it.

## The driver protocol

A driver is a process. The suite writes one JSON object per line to its
stdin and reads one per line from its stdout; stderr is free, and is shown
when a case fails. Every line a driver writes is what
[`definitions/schemas/conformance/conformance_driver_line.ml`](../../definitions/schemas/conformance/conformance_driver_line.ml)
says, a worker driver's too, and the suite refuses any other. The driver writes `{"ready": true}` once it can take
operations. When its stdin ends it disposes of its client and exits 0.

**An operation** is `{"id": 7, "op": "emit", ...arguments}`. Operations run
concurrently; each is answered once, whenever it settles, by one of:

| Line | Meaning |
|---|---|
| `{"id": 7, "ok": <value>}` | it succeeded; `null` when there is nothing to return |
| `{"id": 7, "error": {"code": "...", "status": 429, "detail": "..."}}` | the SDK failed it |
| `{"id": 7, "abandoned": true}` | the suite abandoned it, and the SDK reported nothing else |
| `{"id": 7, "unsupported": true}` | this driver has no such operation. It says so at once, before it reads its next operation |
| `{"id": 7, "misuse": "..."}` | the suite's arguments made no sense: the suite's mistake, never the SDK's |

A failure's `code` is the SDK's own, from `definitions/tables/errors/codes.ml`.
`status` is the HTTP status when a server stated one, and absent otherwise.
`failureClass` is a job failure's class
([`FailureClass`](../../definitions/schemas/components/schemas/failure_class.ml))
when it has one, and absent otherwise.
`detail` is the SDK's words, for a person; nothing compares it.

**What the client observes** is written as it happens, with no `id`:

| Line | Meaning |
|---|---|
| `{"state": "open"}` | the transport's connection state changed |
| `{"frame": {"channel": "...", "payload": {...}, "correlationId": "...", "scope": "...", "trace": {"traceparent": "..."}}}` | a frame was delivered on a channel the driver listens to; `correlationId` and `scope` only when the frame has them, and `trace` only when it was delivered in one: [`Delivered`](../../definitions/schemas/client/types/delivered.ml)'s `trace` |
| `{"error": {"code": "...", "status": 401, "detail": "..."}}` | the error stream carried a failure |
| `{"progress": {"upload": 7, "bytesUploaded": 4096, "totalBytes": 9000}}` | the `upload` with that `id` reported how many of its sources' bytes have been sent, those of its further files among them, never the body around them, and how many there are; an `upload-unsized` reports no `totalBytes` |

A driver may report every state its transport passes through or only the
latest: a case waits for a state to be reached and never counts the ones
before it. Frames and failures are sequences: every one, in order.

### Operations

| `op` | Arguments | `ok` |
|---|---|---|
| `open` | `baseUrl`, `token`, `channels` (the global channels its stream names), `timing`, and `renewals` when given: the tokens the client's refresher gives, one each time it is asked, in order, and none once they run out. The refresher makes the token it gives the client's token, as a session does. With no `renewals` the client has no refresher | `null` |
| `close` | | `null` |
| `set-token` | `token`: the credential the client uses from now on | `null` |
| `listen` | `channel`: report every frame delivered on it | `null` |
| `subscribe-resource` | `resource`: take one hold on the resource's scope | `null` |
| `release-resource` | `resource`: let go of one hold | `null` |
| `emit` | `channel`, `payload`, and `scope`, `correlationId`, `continuing`, `child` when given | `{"subscribers": n}`, or `{}` when the gateway gave no count |
| `request` | `operation` (a request channel of the registry), `payload`, `timeoutMs` | `{"response": ...}`, or `{}` when the reply carries none |
| `abandon` | `request`: the `id` of a `request` or an `upload` not yet settled, which its caller now abandons | `null`; that operation then settles as `abandoned` |
| `put` | `name`, `format`, `storageUri`, `bytes` (base64), given as a source that states its length, and any of `language`, `entityTypes`, `sourceResourceId`, `sourceAnnotationId`, `generationPrompt`, `originatedFrom`, `instrument`, `jobId`, `isDraft`, `representations`: the resource's further files, each its `format`, `rel`, `storageUri` and `bytes`, and `language` and `instrument` when it has one | `{"resourceId": "..."}` |
| `upload` | as `put`: the same upload, reporting its progress as it is sent, and one its caller can abandon | `{"resourceId": "..."}` |
| `upload-unsized` | as `upload`, its `bytes` given as a source the driver opens afresh each time the SDK asks, which states no length | `{"resourceId": "..."}` |
| `upload-held` | as `upload`, and `file`: a name for a file the driver writes its `bytes` to and keeps, given as a held source, the handle to that file its SDK takes (`ByteSource`) | `{"resourceId": "..."}` |
| `resize-held` | `file`, named by an `upload-held`; `bytes` (base64): the driver writes these in place of what that file holds | `null` |
| `put-representation` | `resource`, the one the file is added to; `format`, `rel`, `storageUri`, `bytes` (base64), given as a source that states its length, and `language` and `instrument` when it has one | what the gateway answered |
| `put-anchored-text` | `resource`, the one it is the text of; `contentChecksum`, `bytes` (base64), given as a source that states its length, and `replaces`, `language` and `instrument` when it has one | what the gateway answered |
| `get` | `resource`, and `checksum` when given: that of the representation to read | `{"contentType": "...", "bytes": "<base64>"}` |
| `get-stream` | as `get`: read as a stream, to its end | the same |
| `graph` | `resource` | the description the gateway answered |
| `annotations` | `resource` | the annotations the gateway answered |
| `put-message` | `conversation`, `turn`, `name`, `format`, `bytes` (base64), and any of `priorTurnId`, `runId`, `instrument` | `{"resourceId": "..."}` |
| `put-given-text` | `madeAs`, `bytes` (base64) | `{"resourceId": "..."}` |
| `conversation` | `conversation` | the conversation the gateway answered |
| `conversation-run` | `conversation`, `run` | the run the gateway answered |
| `health`, `status`, `current-user`, `protected-resource-metadata` | | what the gateway answered |
| `media-url` | `resource`, `checksum` | `{"url": "...", "expiresInSeconds": n}` |
| `sync` | | `null`, after everything the transport reported before it |

One driver holds one client: a second `open` is misuse.

**An `emit` given `continuing` is made in a span**, as code serving
something else makes it. `continuing` is a W3C `traceparent`: the driver
opens a span of its own, `caller`, whose parent is that trace context, and
emits in it. With `child` as well, it opens a child of `caller`, `callee`,
and emits in that. A case gives `continuing` only where the client runs with
a tracer (`telemetry`, below).

### The live driver

The live driver holds the SDK's client. Its `open` takes `baseUrl`, `token`,
`timing`, and `persist`: with `persist`, the client's cache is kept across a
`close` and the `open` that follows, as storage keeps it across a reload. A
closed client stays the driver's until the next `open`, so a case can ask a
closed client for something. Its operations:

| `op` | Arguments | `ok` |
|---|---|---|
| `observe` | `observer` (a name), `query`: the observer begins observing the live query | `null`, once the state the observer was given at once, the query's state now, has been written |
| `unobserve` | `observer`: it stops | `null` |
| `fresh` | `query`: a one-shot read | `{"value": ...}` |
| `invalidate` | `query`: the caller says the key is out of date | `null` |
| `anchoredText` | `resource`: a one-shot read of its anchored text | `{"value": ...}`: what `browse.resourceAnchoredText` gives |
| `delete` | `resource`, `annotation`: the client deletes the annotation | `null` |
| `addEntityType` | `type`: the client adds the entity type | `{"value": ...}`: whether it was new |
| `addEntityTypes` | `types`: the client adds the entity types | `{"value": ...}`: those that were new |
| `addTagSchema` | `schema`: the client adds the tag schema | `{"value": ...}`: whether the vocabulary changed |
| `markDelegate` | `observer`, `resource`, `params` (what a `mark` job is created with, its motivation among them): the client creates the job and the observer follows it to its end | `null` |
| `yieldDelegate` | `observer`, `params` (what a `yield` job is created with, its context among them), `stallDeadlineMs`: the client creates the job and the observer follows it, giving up on it after that long with nothing heard | `null` |
| `sync` | | `null`, after everything the client reported before it |

A `query` names what is observed: `{"query": "resource", "resource": id}`, and
likewise `annotations`, `events`; `annotation` with `resource` and
`annotation`; `referencedBy` with `resource` and optional `filters`;
`conversations` with optional `filters`; `conversation` with `conversation`;
`conversationRun` with `conversation` and `run`;
`resources` with optional `filters`; `matchedResources` with `search` and
optional `filters`; `entityTypes`; `tagSchemas`; `engines`. Each is a query of
definitions/tables/client/refresh.ml, by its name there. An observer of
`annotations` is given what `browse.annotations` returns
(definitions/tables/client/surface.ml): the list of a resource's annotations,
not the `GetAnnotationsResponse` the cache holds it in.

A job's follower is reported as an observer is: each event it is given is a
`ready` state whose value is the event, its failure a `failed` state, and
its end a completion.

It writes, as they happen:

| Line | Meaning |
|---|---|
| `{"emission": {"observer": "a", "state": {"status": "pending"}}}` | the observer was given a state: `pending`, `ready` with its `value`, or `failed` with its `error` |
| `{"completed": "a"}` | the observer's live query completed |

An observer's states are read as states, not as a sequence: a case waits for
one to be reached, and never counts the ones before it, so an SDK whose
observers see only the latest state conforms. A case makes each state last by
holding back the answer that would end it.

**The state an observer is given at once is written before `observe` is
answered.** A `holds` step does not wait: it reads what the observer holds
at that moment. So a driver that answered `observe` and wrote the first
state from another task, in no order, would now and then be read before it
had said anything.

Its `timing` overrides `busRequestTimeoutMs`, `invalidationWindowMs` and
`jobAskAgainMs` beside the transport's `reconnectMs`, `lazyRemoveMs` and
`lingerMs`.

`open`'s `timing` overrides entries of
[`definitions/tables/client/timing.ml`](../../definitions/tables/client/timing.ml) by
name, so a case does not wait out a production delay. Only a row with a
`record` or a `member` there can be named: the compiler refuses a case that
names another. The wire cases override
`reconnectMs`, `lazyRemoveMs`, `lingerMs` and `emitRetry`; a driver must honour
all four, and answers `misuse` to a name it cannot override. A row a case does
not override keeps the value the table states, and a case may count on it:
`dedup-window` replays `seenEventIdsCount` events, 512, which a client
remembers the ids of.

A driver started with `OTEL_EXPORTER_OTLP_ENDPOINT` in its environment
installs an OpenTelemetry tracer and exports the SDK's telemetry there over
OTLP/HTTP, and has exported all of it by the time it exits. Its tracer's
sampler records every span, or, with `OTEL_TRACES_SAMPLER` set to
`always_off` beside the endpoint, drops every span; it is OpenTelemetry's
variable, which a driver reads itself where its OpenTelemetry SDK does not.
A driver started with neither installs no tracer.

## A case

The worker suite ([worker/README.md](../worker/README.md)) writes its cases in this
format and runs them with this runner, adding four steps of its own.

```json
{
  "about": "what the case holds a client to, in a sentence",
  "source": "where the protocol or the spec states it",
  "planes": ["in-process"],
  "telemetry": "recorded",
  "steps": [ ... ]
}
```

`planes` is given only when the case holds on one signal plane; absent, it
runs on both.
`telemetry` runs the client exporting to a receiver, with a tracer installed;
absent, the client runs with none. `recorded`: its tracer records every
span, and once the driver has exited the suite holds what it exported to
[`definitions/tables/sdk_telemetry/telemetry.ml`](../../definitions/tables/sdk_telemetry/telemetry.ml):
every row arrived, of its kind, with every attribute not marked `only`, and
whatever arrived under a row's name carries only that row's attributes. What
no row names is the driver's process, not the SDK, and is not judged.
`dropped`: its tracer's sampler drops every span, and the suite holds that
every metric row arrived, as `recorded` does, and no span did. A case's
`telemetry` also says which trace each frame the client delivers must be in
(§ What every case holds a client to).
[`definitions/schemas/conformance/conformance_case.ml`](../../definitions/schemas/conformance/conformance_case.ml)
is the format, and its steps are
[`definitions/schemas/conformance/conformance_step.ml`](../../definitions/schemas/conformance/conformance_step.ml)'s.
The compiler holds every case of the corpus to it (`make validate`), and
holds what a case names to the spec: each operation of the gateway's API to
the gateway's document, and each channel and request on the bus to the
registry. A case's name is its file's, and its text is what the compiler's
printer writes of it (`make generate`).

Steps run in order, each waiting for what it states:

| Step | Meaning |
|---|---|
| `{"let": {"name": value}}` | name values for later steps |
| `{"driver": "<op>", "with": {...}}` | the operation succeeds; with `"returns"`, with that value; with `"fails"`, it fails with that failure instead |
| `{"driver": "<op>", "with": {...}, "as": "name"}` | start the operation and go on |
| `{"settles": "name", "returns" or "fails": ...}` | an operation started with `as` settles |
| `{"abandon": "name"}` | the case abandons a request started with `as`, as its caller would |
| `{"settles": "name", "abandoned": true}` | it ended because it was abandoned, and reported nothing |
| `{"wire": "POST /bus/emit", ...}` | the client's next request is this operation of the spec, with each of `status`, `params` (its path's values and its query's), `body`, `token`, `headers` (only the headers named), `answer` given |
| `{"carried": "name", "is": frame}` | the stream a wire step named has carried this frame to the client |
| `{"closed": "name"}` | the request a wire step named has ended with no answer reaching the client: the client closed it, or the proxy kept the gateway's answer from it (`answer-lost`), which the wire step's `status` and `answer` state |
| `{"progress": "name"}` | an upload started with `as`, and not yet settled, has reported all of it sent: every report states the same total, none states less than the one before, and the last states the total |
| `{"state": "open"}` | the transport reaches this state |
| `{"stays": "open"}` | the transport is in this state and has reported no other since the case last read its state |
| `{"frame": "<channel>", "is": {...}}` | the next frame delivered on the channel is this one |
| `{"frames": "<channel>", "count": 512}` | the client delivers this many more frames on the channel |
| `{"error": {...}}` | the next failure on the error stream is this one |
| `{"backend": "<directive>", "with": {...}}` | the backend does something |
| `{"quiet": 300}` | the client sends nothing more for this many milliseconds |

A live case uses these in place of `wire` and `carried`:

| Step | Meaning |
|---|---|
| `{"observe": query, "as": "a"}` | an observer, named `a`, begins observing |
| `{"leave": "a"}` | it stops |
| `{"reaches": "a", "state": {...}}` | the observer comes to hold this state |
| `{"holds": "a", "state": {...}}` | the state it holds now is this one |
| `{"completes": "a"}` | its live query completes |
| `{"fetch": "browse:resource-requested", "payload": {...}, "as": "f1"}` | the client's next request of a service is this one; `f1` is its correlation id, for the backend to answer |
| `{"fetch": "GET /resources/{id}/annotations", "params": {...}}` | its next request of a service is this read over HTTP, which the stand-in Archivist answers from what the case gave it: with a 200, or with the `status` the step states |
| `{"fetches": [ ... ]}` | its next requests are these, in whatever order it makes them |
| `{"scopes": ["..."]}` | the client comes to hold one stream, naming exactly these scopes, that has caught up |

A `wire` step waits for the request to be answered. `"at": "arrival"` reads
it as soon as it arrives, for a request the proxy is holding; `"at": "live"`
waits for a stream to have caught up, after which a frame cannot race the
subscription. `"as"` names the request, and two fields relate it to a named
one: `"follows"` (it arrived after that one was answered) and `"waited"` (it
arrived no sooner than the `Retry-After` that one's answer stated).

A subscription's `body` is read by what it means, not by how a client wrote
it: `global`, `scoped` and `pendingReplies` are always present, an absent
list an empty one, and channels, scopes and awaited replies are in name
order. Every other body is compared as sent.

### Values

A value a step expects is JSON, compared exactly: the same scalars, the same
list, the same keys. Five operators:

- `{"$var": "name"}` takes the value found there the first time the name is
  met; every later use must equal it, and a step's arguments use it as that
  value. `_` takes anything and keeps nothing.
- `{"$fresh": "name"}` takes a value as `$var` does, and only one no
  variable already holds: a request's key of its own, not the last one's.
- `{"$join": ["p-", {"$var": "r1"}, "-2"]}` is the text its parts make.
- `{"$json": {"learned": "given"}}` is a text that is JSON, whose value is the
  one given: how the JSON is spaced, and the order of an object's members, are
  the client's. A step expects one, and never gives one.
- `{"$number": "1E2"}` is a number by the text it is written as. In a step's
  arguments the suite writes it as that text, byte for byte; in a request's
  body a `wire` step expects, the client must have written it as that text,
  which its value alone does not say: `1E2` and `100` are one number.
  `number-written` gives a driver each `read` of
  [`definitions/tables/json/number_cases.ml`](../../definitions/tables/json/number_cases.ml) and
  holds the client to writing its `written`.

The suite binds these before a case begins, and a case takes none of these
names for a value of its own:

| Name | Value |
|---|---|
| `token`, `token2` | two credentials of the case's own principal, a person no other case uses |
| `client` | that principal's DID |
| `participant` | the DID of the participant the suite plays |
| `participantRoles` | the roles its token carries, which the gateway stamps on what it emits (`_roles`) |
| `r1`, `r2`, `r3` | three resource ids no other case uses, in name order |
| `a1`, `a2` | two annotation ids no other case uses |
| `talk1`, `talk2` | two conversation ids no other case uses |
| `resourceScopedChannels` | the channels a resource's scope carries, from the registry |

`open` is given the proxy as its `baseUrl`, and `token` when the step names
no other.

### Backend directives

| Directive | Arguments | Does |
|---|---|---|
| `listen` | `channels`, `scope` | the participant subscribes: globally, or to one scope |
| `emit` | `channel`, `payload`, `scope`, `correlationId` | the participant emits; the gateway must accept it. With the `correlationId` of a request the client sent, it emits in the trace that request was sent under, as a service answers in the trace of what it answers |
| `record` | `resource`, `channel`, `sequence`, `count`, `live`, `payload`, `enriched`, `unscoped` | a persisted event, with `payload` when given, enters the resource's record, or `count` of them at the sequence numbers from `sequence` on; with `live`, each is also published, with the fields of `enriched` added, on the resource's scope, or to every client with `unscoped` |
| `archivist` | `replayFails` | the Archivist fails, or stops failing, the gateway's reads of a record |
| `content` | `resource`, `mediaType`, `bytes` | the Archivist holds these bytes for the resource |
| `representation` | `resource`, `mediaType`, `rel`, `bytes`, `written` | the Archivist holds these bytes as a file of the resource beside its display. With `written`, the file has been written over: a read by the checksum of `bytes` is answered with `written` |
| `description` | `resource`, `graph` | the Archivist holds this description of the resource |
| `annotations` | `resource`, `annotations` | the Archivist holds these annotations of the resource |
| `conversation` | `conversation`, `answer` | the Archivist answers this for the conversation |
| `conversation-run` | `conversation`, `run`, `answer` | the Archivist answers this for the conversation's run |
| `uploaded` | `resource`, `fields`, `bytes`, `representations` | the Archivist recorded this upload, of a resource, a message or a text a model is given, for the case's principal. `fields` is a value the step expects: each field's text, by its name. `representations` is the bytes of each of the resource's further files, in order; without it, the upload brought none. A field said twice, or a file the route does not take, fails the step |
| `added` | `resource`, `fields`, `bytes` | the Archivist added this file to the resource, and no other, for the case's principal, and was sent it with these fields and bytes each time. `fields` is as for `uploaded`, and so is what fails the step |
| `address-opened` | `url`, `mediaType`, `bytes` | a player, given `url` and no credential, reads it and is answered these bytes with this media type. `url` is under the client's base URL, so the read goes through the proxy, and a `wire` step reads it as it reads a request of the client's |
| `refuse` | `wire`, `status`, `retryAfter`, `headers` (any other header the answer declares, such as a 401's `WWW-Authenticate`), `body`, `times` | the proxy answers the next `times` such requests itself, as the spec lets a gateway answer |
| `unanswered` | `wire`, `times` | the proxy reads the next `times` such requests whole and closes each one's connection with nothing written |
| `answer-lost` | `wire`, `times` | the proxy passes the next `times` such requests on, records the gateway's answer to each, and closes each one's connection with none of it written |
| `hold` | `wire` | the proxy keeps such requests waiting |
| `release` | | held requests go through |
| `rechunk` | `bytes` | streams reach the client this many bytes at a time |
| `carry` | `frame`, `id` | the proxy writes a `bus-event` whose data is `frame` between two of the gateway's events, and records it among the events each stream it is written onto carried: a frame the gateway never sends, such as one BusFrame refuses or one whose payload is not its channel's, or one the gateway sends only when it exports, whose payload's trace field carries the trace it was sent in. With an `id` it goes under it onto every stream the client has open, as the gateway sends an event on both streams of a handoff; without one, onto the stream the client opened last. A wire case carries a frame a client refuses only when that names no reader, which a driver reports as a failure on the error stream: a wire driver has no line for a refusal its channel's readers are told of |
| `cut` | | every connection the client has ends |
| `down`, `up` | | the gateway is unreachable; it is back |

An `emit` whose payload a client turns away says so beside `with`, as
`turnedAway`: `"refused"`, a payload a client refuses, reading none of it;
or `{"readWithout": ["code"]}`, one it reads without the members named (each
by the names of the members it is within and its own, joined by dots), which
hold no value it recognizes, as a failure's code no client knows. Every
SDK's corpus walk reads the marker, and reads every payload it does not mark
whole. The compiler refuses the marker on any other directive.

## Cases built from a table

[`definitions/tables/client/refresh.ml`](../../definitions/tables/client/refresh.ml)
says what each event on the bus, and the reopening of a dropped stream, does
to a client's cache. [refresh_cases.ml](../ocaml/sdk/refresh_cases.ml)
builds a live case from each row, named `refresh-<trigger>`, and the suite
runs them beside the cases in `live/`. Each has a client observe every live query the table
names, on two resources and two conversations; causes the row's trigger; and expects exactly what
the row says: a request for each query it refetches, of the keys it reaches,
the written value where it writes, `bus.not-found` where it removes, and
nothing else. A row is held by being built: a trigger the builder cannot
cause, or a query it does not observe, fails the suite.

## What the live layer cannot show

A clause of CACHE-SEMANTICS that no case holds, and why:

| Clause | Why no case holds it |
|---|---|
| B4, one observable per key | It is the identity of an object in the client's own language; nothing of it crosses to the suite. What it is for, shared work, is B3. |
| B11, observables live as long as the cache | It is memory the client keeps, with no effect an observer or the wire can see. |
| B12, handlers are additive | It is a rule about how the code is written. Its effect is the `refresh-*` cases, each holding one trigger to exactly what it refreshes. |
| B17, the save's debounce, the storage document's version | They are the storage adapter's, below what a driver's `persist` reaches. `rehydration` holds what they are for: a value saved by one client is the next one's. |

## What an SDK cannot be put through

An SDK's line may name wire cases its driver cannot run, each with why
(`exempt` in its entry in `sdks`). An exemption is held as a case is:
the suite runs the case and requires the driver to answer `unsupported`
to what it asks, so an exemption that has stopped being true fails, and a
driver that answers `unsupported` to a case it is not exempt from fails that
case.

The implementation manifest supplied by the consumer repository lists each driver's
exemptions and the reason for each. The C# driver runs every wire case.

## Cases that restate a table

Where a case states what a spec table already states,
[restated.ml](../ocaml/sdk/restated.ml) holds the case to the table, so a table that changes fails the case rather than
leaving it to agree with a client about the old value: `failure-codes`
against the wire codes and their client codes, `emit-budget-spent` against
the emit budget, `dedup-window` against the number of event ids a client
remembers.

## Adding an SDK

Implement the wire, live, and (where supported) worker driver in the SDK's own repository. Add its command arrays to the consumer-owned implementations manifest and run the corresponding suite. This repository deliberately does not prescribe SDK source paths or build commands.

## Running it

The implementation and its drivers are built in their owning repository and
named in an implementation manifest. This suite does not build consumer
code. `nats-server` must be on `PATH`. From the repository's root:

```bash
dune build --root conformance/ocaml
```

```bash
./conformance/ocaml/_build/default/bin/main.exe sdk --implementations /absolute/path/to/implementations.json
```

The suite runs four workers unless `-j` says otherwise.
