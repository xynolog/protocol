# Transport Contract

What a Xynolog client and the bus promise each other, whatever carries the
bus. Every SDK implements this contract, and every consumer of an SDK may
rely on it. What the HTTP wire adds — the routes, the ids on the stream,
the order of a replay, the limits — is
[TRANSPORT-HTTP.md](./TRANSPORT-HTTP.md).

If the code deviates from what is written here, the code is wrong, or this
document is wrong and is corrected deliberately. There is no third option.

**How this document is held.** Each rule ends with *Held by* and the cases
that fail when a client or a gateway breaks it: a case of the SDK
conformance suite ([`conformance/sdk`](../conformance/sdk/README.md),
which every SDK runs), a file of the gateway suite
([`conformance/ocaml/gateway`](../conformance/ocaml/gateway/README.md)), or
a test of the reference implementation. A rule marked "Held by no case" is
one nothing checks. Nothing checks the names themselves: that a case named
here exists, or that each wire case of the SDK suite is named by one of the
transport documents.

## The transport

Two primitives carry everything on the bus: an **emit**, one frame out, and
the **stream**, frames in. Beside them, plain request and response carries
bytes (a resource's content) and the gateway's own answers (health, status,
who the caller is, tokens).

A **frame** is an envelope and a payload. The envelope says where the frame
goes: its `channel`; a `scope`, when it belongs to one resource; a
`correlationId`, when it is a request or the reply to one. The payload is
the channel's own type and carries no routing.

A frame carries what `BusFrame` names and nothing more. A reader holds
every frame it is given to `BusFrame` before it delivers it, through the
table a payload is held to (§ Identity), and refuses one with a fault: one
that is no JSON, lacks its `channel` or its `payload`, holds a member of a
kind `BusFrame` does not allow, carries a member `BusFrame` does not
name, or holds a number no double holds (below). A refused frame is not delivered, and the stream goes on to the
frames after it. Its first fault
([`Fault`](../definitions/schemas/client/types/fault.ml)) is named by its way
from the frame: a
member of the frame (`correlationId`, `payload`, or one `BusFrame` does not
name), or, for a fault within its payload (one a typed read finds, or a
number no double holds, below), `payload.` and the way within it
(§ Identity). One whose `channel` is a text of at least
one character, and that carries no `scope` or one that is a resource's
id (a scope that holds null is carried, and is no resource's id), names
its readers, and they are told of it as they are of a payload that is
not its channel's: its frame refusal
([`FrameRefusal`](../definitions/schemas/client/types/frame_refusal.ml)) is
given in its place, on the transport's frames and on every typed read of
its channel in its scope, naming its channel, the way to its fault and why,
with its payload as it came (none for a frame that holds a number no
double holds, whatever its first fault, below), its scope, and its `correlationId` whenever
that can be read: when the frame carries one `BusFrame` allows. A request
awaiting the reply that correlation id names is told of the refusal at
once (§ Identity). Every SDK's transport gives it
as its own kind of item: Rust as `Err(FrameRefusal)`, Go as a
`*FrameRefusal` error beside the frame's channel and scope, Python as a
`FrameRefusal` in the frame's place, Kotlin as a `FrameRefusal`, which is,
as `Frame` is, `Carried`, Swift as `Carried.refused`, where a frame is
`Carried.frame`, C# as a `FrameRefusal`, which is, as `ReceivedBusFrame`
is, `Carried`, and TypeScript as a `FrameRefusal` in the
payload's place on the frame's scope. Every other refused frame names no
reader, whatever its first fault: one that is no JSON object, that carries
no `channel` or one that is not a text of at least one character, or that
carries a `scope` that is not a resource's id. It is told to the error
stream: as `error`, with no status, saying "the stream carried what is not
a frame: " and then its first fault, in the words a request's refusal says
it in.
*Held by `definitions/tables/bus/frame_cases.ml`, `sdk/python/sdk/tests/test_http_transport.py`, `sdk/rust/http-transport/tests/stream.rs`, `sdk/go/stream_test.go`, `sdk/kotlin/sdk/src/test/kotlin/xynolog/http/StreamTest.kt`, `sdk/swift/sdk/Tests/XynologTests/FrameCasesTests.swift`, `sdk/csharp/sdk/tests/Xynolog.Tests/FrameCasesTests.cs`, `sdk/typescript/http-transport/src/transport/__tests__/actor-state-unit.test.ts`.*

A payload's `number` member, and a number a payload carries without
reading it (as an open extension carries a member it does not name), is
read as the IEEE 754 double nearest its text, and written as ECMA-262's
Number::toString writes that double, as RFC 8785 writes a number
(§ 3.2.2.3): a whole number below 10^21 in magnitude as its digits (`3`,
not `3.0`), a number of at least 10^-6 and below 10^21 in magnitude as a
decimal with no trailing zero (`0.5`), any other with an exponent
(`1e+21`, `1e-7`), each in the fewest digits that read back as its double,
and negative zero as `0`. A number is interoperable only within I-JSON's
bound (RFC 7493 § 2.2): an integer past 2^53 in magnitude is one a reader
that holds a JSON number as a double does not hold exactly, and it is
written as the double nearest it (`9007199254740993` as
`9007199254740992`), by an implementation that holds it exactly too. So
every implementation writes the same number as the same text, whatever
text it was read as and whether or not it reads it. One place takes a
whole number at its exact value instead, and only that place: the body of
an annotation a builder is given, from which the annotation's id is
derived (the id itself is text, not a number). The derivation every
builder uses takes each whole number in that body at the value it is
given, never as the double nearest it, and refuses one past 2^53 in
magnitude: the annotation is not built. A body given as the caller's own
values holds what the caller's language holds, so a number the caller
already holds as a double is that double. A body read from text, as a
runner of the table reads each case's, holds each whole number at the
exact value its text states (`9007199254740993`, `9007199254740993.0` and
`9.007199254740993e15` are one number, which no double holds). No reader
of received text changes: each still reads a number as the double nearest
it. A NaN or an infinity
has no JSON text (RFC 8785 § 3.2.2.3): a payload holding one is refused
by the call that would write it, in the caller's own call, and nothing is
sent or published; it is never written as `null`. A received `NaN`,
`Infinity` or `-Infinity`, or any other bare word, is no JSON: a line, a
response's body, a stored value or a token's claims holding one is read as
no JSON, wherever it holds it, and never as a number. So is a received
string holding a raw character below U+0020, in a value or in a member's
name, whether or not a schema names its member: RFC 8259 (§ 7) has each
such character escaped, so a line, a response's body, a stored value or a
token's claims holding one is read as no JSON, and never as the string.
*Held by `definitions/tables/bus/frame_cases.ml`, `definitions/tables/session/cases.ml`, `definitions/tables/session/cache_cases.ml`, `definitions/tables/annotations/id_cases.ml`.*

A received text that
IEEE 754's rounding takes past the greatest finite double, to an infinity
(`1e400`, `-1e400`, an integer of 400 digits, `1e9223372036854775808`,
whose exponent no 64-bit integer holds), is read as no number,
wherever a frame holds it and whether or not its channel's schema names
its member: the frame is refused for it, `malformed` at the member that
holds it, before any typed read, after any fault of the frame's own
members and at the first such number the line holds; the refusal of a
frame that holds one carries no payload, whatever its first fault, since no
SDK can give that payload as it came. Off the stream it is no JSON, as a
bare word is: a response's body, a stored value or a token's claims
holding one, wherever it holds it and whether or not a schema names its
member, is read as no JSON. A token whose claims hold one has no `exp`, as
one whose `exp` is no number has none, and the sign-in store's file that
holds one is no document. The
greatest finite double (`1.7976931348623157e308`) is a number, and a
received text that rounds below the least positive double is 0, whatever
its exponent (`1e-9223372036854775809`).
*Held by `definitions/tables/json/number_cases.ml`, `definitions/tables/bus/frame_cases.ml`, `definitions/tables/session/cases.ml`, `definitions/tables/session/cache_cases.ml`, `definitions/tables/sign_in_store/cases.ml`, `sdk/wire/number-written`.*

The **registry**, written in [`definitions/tables/bus/registry.ml`](../definitions/tables/bus/registry.ml), is the authority for channels. It classifies each on independent axes:
whether it is half of an operation (a request, its result, its failure);
otherwise its kind (a command or an event); its audience (every client, the
clients holding a resource's scope, or only the clients that declare it);
whether it is an event of the record; and whether emitting it writes.
[EVENT-BUS.md](./EVENT-BUS.md) describes the axes, and
[CHANNELS.md](./CHANNELS.md) lists the channels.

## The surface

The TypeScript rendering, in `@xynolog/core`, is the reference. Another
language's SDK offers the same operations in its own idiom.

**`ITransport`: the bus**

| Operation | What it is |
|---|---|
| `emit(channel, payload, envelope?)` | Sends a frame. The envelope carries a scope and a correlation id, when the frame has them. Resolves with the number of clients the gateway reached, or with no count |
| `stream(channel)` | The payloads arriving on a channel |
| `frames(channel)` | The frames arriving on a channel: each payload with its correlation id and scope |
| `on(channel, handler)` | Calls a handler for each payload on a channel, and returns what removes it |
| `isSubscribed(channel)` | Whether the transport receives that channel |

**`ITransport`: the connection**

| Operation | What it is |
|---|---|
| `baseUrl` | Where the transport is connected to |
| `state$` | The connection's state, as it changes |
| `errors$` | The errors the transport raises that belong to no one request |
| `subscribeToResource(resourceId)` | Joins a resource's scope, and returns what leaves it |
| `trackReply(correlationId)` | Says a reply to this correlation id is awaited, and returns what stops the wait |
| `bridgeInto(bus)` | Delivers what the transport receives onto a client's bus |
| `dispose()` | Ends the transport |

`Bus` (`@xynolog/core`) is the typed bus over any transport, and a client hands its own out as `client.wire`. Its `request(operation, payload, timeoutMs?, signal?)` is a request and its reply.

**`IContentTransport`**: `putBinary`, `putRepresentation`, `putAnchoredText`, `putMessage`, `putGivenText`, `getBinary`, `getBinaryStream`, `getAnchoredText`, `getResourceGraph`, `getAnnotations`, `getConversation`, `getConversationRun` and `dispose`.

**`IGatewayOperations`**: `getCurrentUser`, `getMediaUrl`, `getProtectedResourceMetadata`, `healthCheck` and `getStatus`.

The lists above are held to the interfaces. This compiles only while each list names exactly its interface's members:

```ts
import type { ITransport, IContentTransport, IGatewayOperations } from '@xynolog/core';

type Exactly<T, K extends keyof T> = Exclude<keyof T, K> extends never ? true : never;

export const transport: Exactly<ITransport,
  | 'emit' | 'stream' | 'frames' | 'on' | 'isSubscribed'
  | 'baseUrl' | 'state$' | 'errors$' | 'subscribeToResource' | 'trackReply' | 'bridgeInto' | 'dispose'> = true;
export const content: Exactly<IContentTransport,
  | 'putBinary' | 'putRepresentation' | 'putAnchoredText' | 'putMessage' | 'putGivenText'
  | 'getBinary' | 'getBinaryStream' | 'getAnchoredText' | 'getResourceGraph'
  | 'getAnnotations' | 'getConversation' | 'getConversationRun' | 'dispose'> = true;
export const gateway: Exactly<IGatewayOperations,
  'getCurrentUser' | 'getMediaUrl' | 'getProtectedResourceMetadata' | 'healthCheck' | 'getStatus'> = true;
```

`ITransport` is the bus. `IContentTransport` carries bytes, which never
ride the bus; a resource's description as linked data; a resource's
annotations, which grow without a bound; and a conversation and a run of one,
which grow as they are added to.
`IGatewayOperations` is what a gateway answers for itself; a transport with
no gateway behind it does not implement it.

## Delivery

### A guarantee comes from an identity

A client's stream can be interrupted in two ways. It can **drop**: for a
while there is no connection, and frames published then are not sent to it.
Or it can be **handed over**: what the stream carries changes, a new
connection opens before the old one closes, and for a moment both carry the
same frames.

Every frame has an identity that is the same on every connection. What a
client is promised about a frame across either depends on one thing: what
that identity lets the gateway and the client do.

- By its identity, a client recognises a frame it has already been given. A
  handover cannot double it.
- If that identity is also a **position** in a sequence someone keeps, the
  gateway can be asked for everything after it. A drop cannot lose it.
- An identity that names nothing the gateway keeps gives it nothing to send
  again: the frame reaches whoever is connected when it passes.

### The three classes

| | **Positioned** | **Correlated** | **Passing** |
|---|---|---|---|
| Which frames | an event of the record, delivered on its resource's scope | the reply to a request | every other frame |
| Its identity | its place in that resource's record | the request it answers | its publication: one id, given when it is published |
| Across a handover | delivered once | delivered once | delivered once |
| Across a drop | replayed: the client names, per scope, the last position it holds | sent again: the client names the replies it still awaits | **lost** |
| Bound | what the record still holds | how long the gateway retains a reply | none |
| Past the bound, or with no position yet | `bus:resume-gap` names the scope | the request's own timeout | nothing: there is no signal |
| Reaches | every client holding the scope | the one client, and principal, that asked | every client subscribed |
| So a consumer may | apply each once, in order | await it inside its deadline | act only in ways that are safe when missed |

A channel's class follows from the registry's axes and is generated beside
them, as `delivery` in `CHANNEL_ATTRS` (`@xynolog/core`): an operation's
result and failure are correlated; an event of the record whose audience is
a resource's scope is positioned; every other channel that crosses the wire
is passing.

- **Positioned.** A client that reopens its stream is sent each scope's
  events after the last one it delivered, once and in order.
  *Held by `sdk/wire/resumption`, `sdk/wire/dedup-window`, `gateway/stream`.*
- **Positioned, past the bound.** When the gateway cannot replay what a
  scope missed it says so, on that scope, and delivers what it still can.
  The client then asks again for what it holds of that scope.
  *Held by `gateway/stream`, `sdk/live/refresh-bus-resume-gap`.*
- **Positioned, from the start.** A scope on which the client has been
  given no position has nothing to resume from. The gateway tells the client
  where the scope begins on its stream, and the client asks again for what it
  holds of it: an event recorded before then is in what it is answered. So
  an event that comes after the client asked, and before its stream carries
  the scope, is not missed.
  *Held by `gateway/stream`, `sdk/live/recorded-before-the-scope`, `sdk/live/recorded-while-down`, `sdk/live/recorded-while-away`.*
- **Correlated.** A reply reaches only the client and principal that made
  the request. One published while the requester's stream was down is sent
  again when the stream reopens, and one carried by both connections of a
  handover is delivered once.
  *Held by `sdk/wire/pending-replies`, `sdk/wire/overlap-dedup`, `gateway/stream`, `gateway/replicas`.*
- **Passing, across a drop.** A frame published while the stream is down is
  not carried by the stream that reopens.
  *Held by `sdk/wire/passing-across-drop`.*
- **Passing, across a handover.** A frame published while both connections
  are open is carried by both under one id, and the client delivers it once.
  *Held by `sdk/wire/passing-across-handoff`, `gateway/stream`, `gateway/replicas`.*

Six channels carry events that are in the record and are passing all the
same: `yield:created`, `yield:updated`, `yield:cloned`, `yield:moved`,
`frame:entity-type-added` and `frame:tag-schema-added`. The record is kept
per resource, and these are delivered to every client on no scope, so they
have no position a client could resume from.
*Held by `sdk/typescript/core/src/__tests__/bus-classification.test.ts`.*

A **request**, as the service that answers it receives it, is a passing
frame: a service whose stream is down when a request is published is not
sent it later, and the requester's deadline is the bound.
*Held by no case.*

### What repairs a passing frame

Nothing in the transport. A consumer that keeps state from passing frames
repairs a drop by asking:

- **The cache** asks again, when its stream reopens after a drop, for what
  passing events feed and it holds, and asks for nothing after a handover or
  at the first open
  ([CACHE-SEMANTICS B13](CACHE-SEMANTICS.md), from
  the `reopened` row of [`definitions/tables/client/refresh.ml`](../definitions/tables/client/refresh.ml)).
  *Held by `sdk/live/missed-while-down`, `sdk/live/refresh-reopened`, `sdk/live/reconnect`, `sdk/live/first-open`.*
- **A job's follower** asks for the job's status when its stream
  reopens ([JOBS.md](./JOBS.md#following-a-job)).
  *Held by `sdk/live/job-across-drop`, `sdk/live/job-failed-unheard`, `sdk/live/job-cancelled-unheard`.*
- **A client that follows every job** lists the jobs again when its stream
  reopens ([JOBS.md](./JOBS.md#following-every-job)).
  *Held by `definitions/tables/client/state_units.ml`.*
- **A follower of the record**, a service that keeps a projection of the
  record (the Weaver's graph, the Smelter's vector index), reads the record
  by position. The record is a set of logs, one for each resource, one for
  each conversation, one for the vocabulary and one for each principal, each
  with a name and numbered from 1 with no holes ([ARCHIVIST.md](./ARCHIVIST.md#the-event-log)). Which
  log an event is in is its channel's `stream` in
  [the registry](../definitions/tables/bus/registry.ml). A follower follows
  every log of each kind it says it follows, and no other. It keeps a
  **cursor** for each log it follows: the last event of it taken.
  - A cursor moves by one, by taking the event right after it: applying it,
    or applying it as nothing where the projection has no use for its type.
  - A delivered event is a hint. At or below the cursor it is dropped; right
    after it, it is taken; further on, the log is read from the record after
    the cursor, and what is read is taken in order. No event is applied out
    of its log's order.
  - A follower receives every event of the record of a log it follows, so a
    gap is always a miss.
  - At its start, and each time its stream opens after a drop, it sweeps:
    each log it follows is taken up to what the record holds.
  - An event the projection refuses as recorded is taken as nothing, and
    counted. One whose taking fails for a passing reason (the store did not
    answer) stops its log where it is: the cursor stays, the log's later
    events wait, and the next sweep takes the log on from there.
  - A log with no cursor at the start is started the projection's own way:
    from its first event, or as the projection rebuilds itself, and then from
    the log's last event as it was before. A log first met after the start
    is a new one, and is taken from its first event.

  *Held by `definitions/tables/follower/follow_cases.ml`, run by `images/packages/rust/service/tests/follow_cases.rs`.*

A row of the refresh table whose trigger is a passing channel may only
refetch, and `reopened` refetches whatever it does: the table's generator
refuses anything else.
*Held by `sdk/codegen/test/cache_refresh.ml`.*

### Order

- Frames on one channel reach a subscriber in the order they were emitted.
  Across channels there is no order.
  *Held by `gateway/stream`.*
- A subscriber receives what is published while it is subscribed, and what
  its class replays. Nothing else.
  *Held by `gateway/stream`.*

## The connection

A client holds **one stream**. It names the client's global channels and
one entry per resource scope the client holds.

### State

```
'initial' | 'connecting' | 'open' | 'reconnecting' | 'degraded' | 'unauthenticated' | 'closed'
```

The state answers "can the bus deliver?", and is read as a current value: a
subscriber is given the present state at once.

- **`open` is left only when the stream drops.** A transport that changes
  what its stream carries without missing anything stays `open`, so `open`
  reached again always means something may have been missed. Consumers that
  repair a drop act on exactly that.
  *Held by `sdk/wire/subscribe-matrix`, `sdk/wire/passing-across-handoff`, `sdk/wire/dedup-window`.*
- **A stream that stays down** is `reconnecting`, then `degraded` once it
  has been so for `degradedThresholdMs`, and opens again by itself. A
  dropped stream is a state, never a failure.
  *Held by `sdk/wire/outage`.*
- **`unauthenticated`** means the transport is not attempting: it has no
  credential, or the one it has was refused (§ A refused credential). A
  refused credential is not sent again. The transport waits, with no
  request, and opens its stream when it is given another.
  *Held by `sdk/wire/unauthenticated`, `sdk/wire/stream-credential-limit-renewed`.*
- **`closed`** is terminal: the client was disposed.
  *Held by `sdk/wire/request-closed`.*

The timing a client keeps is [`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml),
from which every SDK generates its constants.

### Failures

Everything a server refused, and every request the gateway never answered,
is reported on the error stream as it is thrown to its caller, under a code
from [`definitions/tables/errors/codes.ml`](../definitions/tables/errors/codes.ml).
So is every line the stream carried that names no reader (§ The transport).
A refusal that is itself the answer to what was asked is neither thrown nor
reported: of a resource's anchored text, a 406, and a 404 whose `code` is
`representation`
([W3C-SELECTORS.md A2](./W3C-SELECTORS.md#the-anchored-text-of-a-resource)).

- **A listener taken as soon as the client is made hears every failure**,
  from the transport's first request on, even when that request was refused
  before the listener was taken. Of what was met before the first listener
  was taken, the latest `errorsKeptForFirstReaderCount` are kept for it, in
  the order met; the oldest is dropped beyond that.
  *Held by `sdk/wire/stream-rate-limited`, `sdk/rust/http-transport/tests/stream.rs`.*
- A refused stream is reported, and opened again no sooner than the
  refusal's `Retry-After`; a stream whose credential was refused waits for
  another credential instead (§ A refused credential).
  *Held by `sdk/wire/stream-rate-limited`, `sdk/wire/unauthenticated`.*
- **A read that got no answer is sent once more**, after
  `requestRetryPauseMs`: one whose connection failed, or closed before any
  response came. A read unanswered at its deadline is not sent again
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)), and
  nor is the naming request of an agent's sign-in
  ([TRANSPORT-HTTP.md § An agent's sign-in](./TRANSPORT-HTTP.md#an-agents-sign-in)).
  A session's ask of who its token is, which `validate` makes, is a read
  and is sent once more ([`definitions/tables/session/cases.ml`](../definitions/tables/session/cases.ml), `startup`).
  It is sent again only for want of an answer: the `transport` rule does not
  apply to it, so an answer with any status, 503 among them, is never
  followed by another ask ([`definitions/tables/retry/rules.ml`](../definitions/tables/retry/rules.ml)).
  *Held by `sdk/wire/read-unanswered`.*
- **An upload that got no answer is sent once more**, after
  `requestRetryPauseMs`, with the key it was first sent with: one whose
  connection failed or closed before its answer reached the client, and one
  answered with a status the `transport` rule retries for a keyed request
  ([`definitions/tables/retry/rules.ml`](../definitions/tables/retry/rules.ml)).
  Its source is opened again and sent whole, whether it states its length
  or not ([`ByteSource`](../definitions/schemas/client/types/byte_source.ml)).
  The Archivist answers the repeat as it answered the first: with the
  resource the first made, so that the upload resolves with its id, or with
  the representation the first added.
  *Held by `sdk/wire/upload-unanswered`, `sdk/wire/upload-unsized-unanswered`, `sdk/wire/upload-answer-lost`, `sdk/wire/representation-answer-lost`, `definitions/tables/retry/cases.ml`.*
- A gateway that cannot be reached fails an emit or a read as `unavailable`
  once its attempts are spent.
  *Held by `sdk/wire/unreachable`.*

### A refused credential

A request's credential is refused when the gateway answers with the status
of [`definitions/tables/errors/codes.ml`](../definitions/tables/errors/codes.ml)'s `unauthorized`
(401), or with one of its `limitRefusals` (429 with the `code`
`refusal-rate`: a limit that answers only a request whose token has already
failed verification). Whatever the request (an emit, the stream's
connect, a read or an upload, one of the gateway's own operations), a client
that can renew its token does the same:

- **It renews the token once and sends the request again** at once, with
  the token it is given, when that is not the one refused. A request sent
  again and accepted settles as if it had never been refused, and the
  refusal is not reported.
  *Held by `sdk/wire/emit-credential-renewed`, `sdk/wire/emit-credential-limit-renewed`, `sdk/wire/request-credential-renewed`.*
- **It fails as `unauthorized`** when it is given no token, or the one it
  is given is refused too, with the status the gateway answered: a
  `refusal-rate` refusal is never `rate-limited`. The request is not sent a
  third time, and the failure is reported on the error stream.
  *Held by `sdk/wire/emit-credential-refused-twice`, `sdk/wire/request-credential-limit-refused-twice`.*
- **The stream** reports each refused connect as `unauthorized`, renews once
  per outage, and opens with the token it is given; until it has one it is
  `unauthenticated`.
  *Held by `sdk/wire/stream-credential-renewed`, `sdk/wire/stream-credential-limit-renewed`.*
- **What renews the token is told which token was refused**, or that the
  request carried none. One that holds another token by then, because a
  renewal already answered an earlier refusal of the token refused, gives
  the token it holds and renews nothing: a refusal that arrives after the
  renewal costs no second one.
  *Held by `definitions/tables/session/cases.ml`, its refusal rows, and by `sdk/typescript/http-transport/src/transport/__tests__/http-transport.hooks.test.ts`, `sdk/python/sdk/tests/test_refused_token.py`, `sdk/go/stream_test.go`, `sdk/rust/http-transport/tests/upload.rs`.*

A refused credential is renewed, never retried: no retry rule is asked
about it, and it never waits out a `Retry-After`. A client that cannot renew
its token takes the refusal as final at once, and so does an agent's
sign-in, of the token it was just granted
([TRANSPORT-HTTP.md § An agent's sign-in](./TRANSPORT-HTTP.md#an-agents-sign-in)).

### Scopes

`subscribeToResource(resourceId)` takes one hold on a resource's scope and
returns what lets it go.

- A scope is on the stream from its first hold to its last release. Holds
  are counted per resource.
  *Held by `sdk/wire/subscribe-matrix`.*
- Distinct resources compose: one stream carries any number of scopes, each
  held and released on its own.
  *Held by `sdk/wire/subscribe-matrix`, `gateway/stream`.*
- A scope keeps its position after it is let go: taken again, it resumes
  from there.
  *Held by `sdk/live/refresh-bus-resume-gap`, `sdk/live/recorded-while-away`.*

Application code does not call this. A live query of a resource holds the
resource's scope while it is observed: freshness follows observation.
*Held by `sdk/live/scope-by-observation`.*

## Emits

`emit(channel, payload, envelope?)` sends one frame.

- **It resolves when the gateway has accepted it**, with the number of
  subscribers the frame reached, or with nothing when there is no count. An
  absent count stays absent: it is never a zero. No subscriber has
  acknowledged anything.
  *Held by `sdk/wire/emit-counted`, `sdk/wire/emit-uncounted`.*
- **Emits are unordered.** Two emits from one caller may reach a handler in
  either order. A handler that needs an order finds it in the payload.
  *Held by no case.*
- **An emit refused by a limit is sent again**, no sooner than the
  refusal's `Retry-After`, inside the budget `emitRetry`. With the budget
  spent it fails as `rate-limited`. A `refusal-rate` refusal is a refused
  credential, not this.
  *Held by `sdk/wire/emit-rate-limited`, `sdk/wire/emit-budget-spent`.*
- **An emit whose credential is refused** is renewed, as
  § A refused credential says.
  *Held by `sdk/wire/emit-credential-renewed`, `sdk/wire/emit-credential-refused-twice`.*
- **A renewed credential starts a fresh `emitRetry` budget.** The attempts
  made before the renewal are not counted against it, and its backoff
  begins again, so an emit spans at most two budgets: the one before the
  renewal and the one after.
  *Held by `sdk/wire/emit-budget-renewed`.*
- **An emit refused outright fails** with the refusal's code, is reported
  on the error stream, and is not sent again.
  *Held by `sdk/wire/emit-refused`.*
- **`scope`**, when set, makes the emit a broadcast on that resource's
  scope: only subscribers holding the scope receive it.
  *Held by `sdk/wire/emit-counted`, `gateway/stream`.*

## Requests

`Bus.request(operation, payload, timeoutMs?, signal?)` is an emit that
expects a correlated reply. The operation is its request channel; its
result and failure channels are the registry's.

- **One emit, one id.** The request carries a correlation id of the client's
  making on its envelope, never in its payload, and resolves with the
  response of the reply that carries the same id.
  *Held by `sdk/wire/request-reply`, `sdk/wire/job-create`.*
- **It is not sent before its reply can arrive.** A request waits, inside
  its own deadline, for the stream to be `open`.
  *Held by `sdk/wire/attach-gate`.*
- **Its id is tracked until it settles.** A client names the replies it
  still awaits whenever it opens a stream, and stops naming one when its
  request has settled.
  *Held by `sdk/wire/pending-replies`, `sdk/wire/request-timeout`.*
- **It settles once**, with the response; or with a failure, under the
  client code the failure's own code becomes; or as a timeout, after
  `busRequestTimeoutMs` unless the caller gave another; or because its
  caller abandoned it.
  *Held by `sdk/wire/failure-codes`, `sdk/wire/request-timeout`.*
- **Its deadline covers all of it**, from the call: the wait for the
  stream to be `open`, the emit with its retries and the waits between
  them, and the wait for the reply. When it falls due the request fails as
  a timeout, and an emit still in flight is given up: the attempt in
  progress is cancelled, and no attempt is made after it.
  *Held by `definitions/tables/client/clock_cases.ml`.*
- **A result with a fault** is no result, wherever the fault is: the
  request fails as `error`, saying the payload is not its channel's and
  naming its first fault, as § Identity says a fault is named.
  *Held by `definitions/tables/resources/reader_cases.ml`, `sdk/go/replies_test.go`, `sdk/typescript/core/src/__tests__/bus-request.test.ts`.*
- **A failure with a fault** is held to its channel's schema as a result
  is: the request fails as `error`, naming its first fault, and a failure
  without words is never given any. A peer sends a code the wire lists,
  and a reader reads a code the wire does not list as absent: the failure
  settles the request as `bus.rejected`, in its own words, and is read
  with no code wherever it is read, by its channel's typed reader too.
  *Held by `definitions/tables/bus/frame_cases.ml`, `sdk/wire/failure-codes`, `sdk/typescript/core/src/__tests__/bus-request.test.ts`, `sdk/go/replies_test.go`, `sdk/rust/sdk/tests/bus.rs`, `sdk/python/sdk/tests/test_transport.py`, `sdk/kotlin/sdk/src/test/kotlin/xynolog/bus/BusTest.kt`, `sdk/swift/sdk/Tests/XynologTests/HTTPTests.swift`, `sdk/csharp/sdk/tests/Xynolog.Tests/TransportTests.cs`, `sdk/haskell/sdk/test/BusCases.hs`.*
- **A request nobody is there to answer** fails as `peer-unavailable` when
  the gateway can tell, and as a timeout when it cannot.
  *Held by `sdk/wire/request-unanswerable`, `gateway/emit`.*
- **A request whose replies the stream does not carry** fails at once as
  `unsubscribed`, and nothing is sent.
  *Held by `sdk/wire/request-unsubscribed`.*
- **A request of a closed client** fails as `closed`, and nothing is sent.
  *Held by `sdk/wire/request-closed`.*
- **Abandonment.** A caller that passes a `signal` can abandon the request.
  It then reports nothing more: what was sent stays sent, the reply stops
  being tracked, and a reply that comes anyway settles nothing. Abandoned
  while it waits for the stream, it is never sent.
  *Held by `sdk/wire/request-abandoned`, `sdk/wire/request-abandoned-waiting`.*
- **There is no retry.** A caller that must complete past its deadline asks
  again.
  *Held by no case.*

## Identity

Every command that needs to know who sent it reads the emitter's DID from
`_userId`, a field stamped on the payload on its way to the bus. A client
does not set it, and a handler honours no identity a client supplied.

- A gateway verifies the caller's token and stamps it, over whatever the
  caller wrote there.
  *Held by `gateway/emit`.*
- A transport in the same process as the services stamps the identity of
  the process it runs as.
  *Held by no case.*
- An SDK delivers a payload as its channel types it: a stamp the channel's
  payload schema does not declare is the bus's, not the payload's, and is
  left out before the payload is held to its schema. A transport's own
  frames are the wire's, and keep every stamp. A member an object's schema
  does not name, where that schema names members and says nothing of
  members it does not name (states no `additionalProperties`), is no fault
  and is read past, at any depth: a typed read holds it not and writes it
  not back, and the transport's own frames keep it. An object whose schema
  names no member and says nothing of others, as `BusFrame`'s `payload`,
  holds whatever members it is given.
  *Held by `sdk/live/job-failed`, `sdk/live/generation-retried`, `sdk/live/job-created`, `sdk/wire/chunked-stream`, `definitions/tables/bus/frame_cases.ml`.*
- A payload with a fault is not its channel's, wherever the fault is.
  Every SDK holds a payload, before it decodes it, to the table of what
  each component schema requires (written from the schemas by
  `the consumer-owned generator`, whose header states the order it is
  walked in), and finds the same first fault: its `member`, the way to it
  (the names of the members it is within and its own, joined by dots; empty
  for the payload itself), and its `reason`, `lacks` (a required member it
  does not carry, or one that holds null where it may not) or `malformed`
  (a member of a kind its schema does not allow, an integer being a number
  with no fractional part; a value its enumeration does not list; a text
  not of its pattern, or with fewer or more code points than it allows; a
  number past its bounds; an array with fewer or more items than it allows;
  or a member a closed object does not name). A member inside a union is
  named as any other. The table states whatever a schema states that some
  SDK's decoding refuses, but a `format` and `uniqueItems`, which none
  refuses. What an SDK's decoding refuses past the table is a fault of the
  payload itself, `malformed` with the empty way: a payload that is no JSON,
  a number past what the SDK's integer holds, and, in Go, Rust, Kotlin and C#,
  whose decoding reads an integer only from a number written without a
  fraction, `1.0` where an integer is required. A typed read tells its reader, in
  place of the frame, and goes on to the frames after it; nothing is
  dropped and nothing is logged instead. It names the fault by its way from
  the frame, `payload.` and the way within the payload (`payload` for the
  payload itself), as it names the fault of a frame its transport refused
  (§ The transport), which it passes on in the same place. Every SDK gives
  either as a `FrameRefusal`. It names the channel, the `member` and the
  `reason`, holds the payload as it came, and carries the frame's
  correlation id whenever that can be read. Rust and Go give it as the
  stream's error, whose words say "a frame on `<channel>` is not that
  channel's: " and then the fault, in the words every SDK says one in
  ([`definitions/tables/client/fault_words.ml`](../definitions/tables/client/fault_words.ml)),
  a request's refusal too. TypeScript, Python, Kotlin and Swift give it as a
  value the reader tells apart from a frame by its `status` (in Swift, its case),
  `refused` where a frame's is `delivered`, and C# as a `Heard<T>` that is
  a `Refused` where a frame's is a `Delivered`. A transport's bridge
  publishes the refusal on the client's own bus in the frame's place; in
  TypeScript, where a reader of payloads tells it apart with `instanceof`,
  in the payload's. A request names a fault of its reply's payload by its
  way within the payload, saying "a payload on `<channel>` is not that
  channel's: " and then the fault. A request is told at once of a reply
  its transport refused, when the refusal carries the request's correlation
  id, and fails with it, as it fails for a reply whose payload is not its
  channel's: under `error`, saying "a frame on `<channel>` is not that
  channel's: " and then the fault. Only a reply whose correlation id cannot
  be read, which carries none, leaves its request to wait out its timeout.
  *Held by `definitions/tables/bus/frame_cases.ml`, `sdk/typescript/core/src/__tests__/bus.test.ts`, `sdk/typescript/http-transport/src/transport/__tests__/http-transport.http-paths.test.ts`, `sdk/python/sdk/tests/test_bus.py`, `sdk/kotlin/sdk/src/test/kotlin/xynolog/bus/BusTest.kt`, `sdk/swift/sdk/Tests/XynologTests/ClientTests.swift`, `sdk/csharp/sdk/tests/Xynolog.Tests/TransportTests.cs`, `sdk/rust/sdk/tests/typed.rs`, `sdk/go/internal/required/required_test.go`.*

## Content and the gateway's own operations

Bytes do not ride the bus.

- An upload carries its bytes unchanged, each field under its own name, and
  resolves with the id the gateway answers.
  *Held by `sdk/wire/content-upload`, `sdk/wire/content-upload-representations`.*
- A file added to a resource is an upload as the others are, to the
  resource's own path, and resolves with the representation the gateway
  answers.
  *Held by `sdk/wire/content-add-representation`, `sdk/wire/representation-answer-lost`, `sdk/wire/representation-refused`.*
- An anchored text is a file added to a resource, by the same path, and the
  client says what every one's `format` and `rel` are. Which bytes it was read
  from, and which text it is in place of, are its caller's to say.
  *Held by `sdk/wire/content-add-anchored-text`.*
- A message is an upload to its turn's own path, and a text given to a model
  one to a path every such text has. Each resolves with the id of the
  resource it is.
  *Held by `sdk/wire/message-upload`, `sdk/wire/given-text-upload`.*
- An upload's bytes are a source that gives the same bytes, from the first,
  each time the upload is sent
  ([`ByteSource`](../definitions/schemas/client/types/byte_source.ml)), so an upload
  sent again has all of its bytes to send. A source may state its length or
  not; the upload carries the same bytes either way. Every client takes a
  source in either of two kinds: produced, which its caller gives as a way
  to open it, or held, a handle its host holds.
  *Held by `sdk/wire/upload-unsized-progress`, `sdk/wire/upload-unsized-unanswered`.*
- **A source the client reads**, every produced one and a held one its
  host's network stack does not send itself, it opens afresh for each
  sending. What it opened it releases, whether the sending succeeds, fails
  or is cancelled; a release that fails changes nothing of the upload, and
  is reported on the error stream as `error`. A held one states one length
  for the whole upload: the size it has when the upload begins, which
  `started` reports. A sending that finds it another size has a source
  that gives other than the length it states. A source that cannot be
  opened or read, or that gives other than the length it states, fails the
  upload as `error`, with the source's own error as its cause, and is
  reported on the error stream. It is not sent again: the source failed,
  not the network. On a host whose network stack sends only a handle it
  reads itself, the client reads a produced source whole into one for each
  sending, so there a produced source is no larger than memory holds.
  *Held by `sdk/wire/upload-held-resized`, `sdk/go/exchange_test.go`, `sdk/rust/http-transport/tests/upload.rs`, `sdk/csharp/sdk/tests/Xynolog.Tests/TransportTests.cs`, `sdk/ocaml/sdk/test/upload_behavior.ml`, `sdk/typescript/http-transport/src/transport/__tests__/http-content-transport.upload.test.ts`.*
- **A held source its host's network stack sends itself**, as a browser's
  does, the client neither opens nor reads nor releases: the stack reads it
  and sends it with the rest of the body. Its length is its size. One the
  stack cannot read fails as the network does, since the client cannot tell
  the two apart: sent once more, then `unavailable`.
  *Held by `sdk/typescript/http-transport/src/transport/__tests__/http-content-transport.xhr.test.ts`.*
- An upload of a resource, or of a file added to one, carries an
  `Idempotency-Key` header of the client's making: a new key for each upload,
  and the same on every sending of it, the one sent again with a renewed
  credential too
  ([`definitions/gateway/paths/upload_resource.ml`](../definitions/gateway/paths/upload_resource.ml)).
  *Held by `sdk/wire/upload-keyed`, `sdk/wire/upload-credential-renewed`.*
- An upload of a message carries none: its path names the turn, and the same
  message put there twice is one turn, so it is sent again as an upload with a
  key is. One of a text given to a model carries none either, and is not sent
  again by the client, whose rules see a POST with no key. Its caller may send
  it again: the same text is one resource.
  *Held by `sdk/wire/message-upload-answer-lost`, for a message.*
- An upload of several files sends each file's bytes as its own source gives
  them, and reports them as one: how many of all their bytes have gone, and
  how many there are.
  *Held by `sdk/wire/content-upload-representations`, `sdk/wire/upload-representations-progress`.*
- What this section says of an upload's source holds of each file's, and the
  upload says how many bytes there are only when every source states its
  length.
  *Held by `sdk/typescript/http-transport/src/transport/__tests__/http-content-transport.upload.test.ts`, `sdk/python/sdk/tests/test_http_content.py`, `sdk/kotlin/sdk/src/test/kotlin/xynolog/http/HttpContentTransportTest.kt`, `sdk/swift/sdk/Tests/XynologTests/HTTPTests.swift`, `sdk/csharp/sdk/tests/Xynolog.Tests/RepresentationUploadTests.cs`, `sdk/rust/http-transport/tests/upload.rs`, `sdk/go/representations_test.go`, `sdk/haskell/sdk/test/HttpCases.hs`, `sdk/ocaml/sdk/test/upload_behavior.ml`.*
- An upload reports its progress as it is sent: how many of its source's
  bytes have gone, never the body around them, and, when its source states
  its length, that length, never less than it last said, and all of it by
  the time it resolves. One whose source states no length says nothing of
  how much there is, and one whose source is empty reports that it began,
  then that none of it has gone
  ([`UploadProgress`](../definitions/schemas/client/types/upload_progress.ml)).
  *Held by `sdk/wire/upload-progress`, `sdk/wire/upload-unsized-progress`.*
- An upload its caller cancels reports nothing more. Its connection is
  closed, nothing is reported on the error stream, and it is not sent again.
  *Held by `sdk/wire/upload-cancelled`.*
- A read returns a resource's bytes unchanged with their media type, whole
  or as a stream; a resource's description is what the gateway answers, and
  so are its annotations; and one that is not there fails as `not-found`.
  *Held by `sdk/wire/content-read`.*
- A conversation, and a run of one, are what the gateway answers, and one that
  is not there fails as `not-found`.
  *Held by `sdk/wire/conversation-read`.*
- The bytes a read returns are the display's, or, given a `checksum`, those
  of the representation of the resource that has it. No client's own `Accept`
  brings it another.
  *Held by `sdk/wire/content-read`, for the display's, and `sdk/wire/content-add-representation`, for a `checksum`'s.*
- A resource's anchored text is asked for by its media type, and is what its
  bytes unpack to, or why there is none
  ([W3C-SELECTORS.md § The anchored text of a resource](./W3C-SELECTORS.md#the-anchored-text-of-a-resource)).
  *Held by `sdk/live/anchored-text-read`.*
- Each of the gateway's own operations is one request to its own path,
  carrying the client's token.
  *Held by `sdk/wire/gateway-operations`, `sdk/wire/media-url`.*
- The address of one file of a resource, for what is given an address and
  nothing else, is made of the client's base URL and the token the gateway
  mints for that file ([TRANSPORT-HTTP.md](./TRANSPORT-HTTP.md), An address
  that opens one file). With it comes how long it is good for, as the gateway
  said it.
  *Held by `sdk/wire/media-url`.*
- An answer with a fault fails as `error`, with the answer's status,
  saying it is not its declared body and naming its first fault, as
  § Identity says a fault is named; it is reported on the error stream too.
  *Held by `sdk/go/replies_test.go`, `sdk/typescript/http-transport/src/transport/__tests__/http-transport.http-paths.test.ts`, `sdk/python/sdk/tests/test_withheld.py`, `sdk/kotlin/sdk/src/test/kotlin/xynolog/http/HttpTransportTest.kt`, `sdk/rust/http-transport/tests/answers.rs`.*
- A read or one of the gateway's own operations whose credential is refused
  is renewed, as § A refused credential says.
  *Held by `sdk/wire/request-credential-renewed`, `sdk/wire/request-credential-limit-refused-twice`.*
- So is an upload whose credential is refused, and its progress, sent
  twice, is never less than it last said.
  *Held by `sdk/wire/upload-credential-renewed`, `sdk/typescript/http-transport/src/transport/__tests__/http-content-transport.xhr.test.ts`.*

## Telemetry

A client that exports telemetry exports the spans and the count
[`definitions/tables/sdk_telemetry/telemetry.ml`](../definitions/tables/sdk_telemetry/telemetry.ml)
lists, each of its kind and with its attributes, and nothing else under
their names.
*Held by `sdk/wire/telemetry`.*

## The bus belongs to the client

A client constructs its own local bus and hands the transport a reference
to it with `bridgeInto`. The transport publishes into it every frame it
delivers. The reference flows from client to transport: a transport never
constructs, replaces or is given a bus any other way.
*Held by no case.*

## A transport with no wire

A transport in the same process as the services it reaches has one
connection, which cannot drop and is never handed over. The three classes
collapse: every frame is delivered once.

- Its state is `open` from construction until it is disposed.
- It tracks no replies, because it can lose none.
- It delivers every channel, so `isSubscribed` is true of each.
- Taking a resource's scope changes nothing it delivers.

*Held by no case.*

## What sits above

The cache ([CACHE-SEMANTICS](CACHE-SEMANTICS.md))
takes four things from the transport, and nothing else:

1. **Scope follows observation.** Observing something of a resource holds
   that resource's scope, and positioned events for it then arrive.
2. **An event refreshes what the cache holds** of what the event is about.
3. **A gap refreshes what the cache holds** of the scope the gateway could
   not cover.
4. **A reopened stream refreshes what the cache holds** of what passing
   events feed.

Which event refreshes what is [`definitions/tables/client/refresh.ml`](../definitions/tables/client/refresh.ml).

## What this document is not

- Not an implementation guide. Each transport's source says how it keeps
  these promises.
- Not the HTTP wire. See [TRANSPORT-HTTP.md](./TRANSPORT-HTTP.md).
- Not a channel inventory. See [CHANNELS.md](./CHANNELS.md).
- Not the bus's own semantics: naming, payload shapes, scoping, what rides
  the bus and what deliberately does not. See [EVENT-BUS.md](./EVENT-BUS.md).
