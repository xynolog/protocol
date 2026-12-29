# HTTP Transport

What the HTTP wire adds to the [transport contract](./TRANSPORT-CONTRACT.md):
the two routes that carry the bus, the ids on the stream, the order of a
replay, how a subscription is handed over, the limits, and what a client
must do to keep the contract's promises over a connection that can drop.
The contract states what is promised. This document states how HTTP keeps
it.

If the code deviates from what is written here, the code is wrong, or this
document is wrong and is corrected deliberately. There is no third option.

The OpenAPI document ([definitions/gateway/openapi.ml](../definitions/gateway/openapi.ml))
is the other half, and the half a machine reads: every route, every status
each answers and its body, the headers, the stream's messages and id
formats, the limits (`x-xynolog-limits`, `maxItems`), and the claims a
token must carry (the `bearerAuth` scheme). This document states what a
schema cannot: order, entitlement, recovery, and what each side does on
its own initiative.

**How this document is held.** As in the contract, each rule ends with
*Held by* and what fails when it is broken: a file of the gateway suite
([`conformance/ocaml/gateway`](../conformance/ocaml/gateway/README.md)),
which checks a running gateway against this document and the spec; one of
the Archivist's suite
([`conformance/ocaml/archivist`](../conformance/ocaml/archivist/README.md)),
for what the gateway passes on; a case of the SDK suite
([`conformance/sdk`](../conformance/sdk/README.md)), which checks every
SDK; or a test of the reference client. "Held by no case" marks a rule
nothing checks.

Neighbouring documents: [EVENT-BUS.md](./EVENT-BUS.md) (channel naming,
payloads, scoping), [CHANNELS.md](./CHANNELS.md) (the channel inventory).

## The two wire primitives

```
Client                                             Gateway
  │                                                  │
  │    POST /bus/emit                                │
  │    { channel, payload, scope?,                   │
  │      clientId?, correlationId? }  →  202         │
  │ ─────────────────────────────────────►           │
  │                                                  │
  │    POST /bus/subscribe                           │
  │    { clientId, global: [...],                    │
  │      scoped: [{scope, channels, lastEventId?}],  │
  │      pendingReplies: [...] }                     │
  │ ◄── event-stream ──────────────────────────────  │
  │                                                  │
```

- `POST /bus/emit` (BusEmitRequest) — one frame out. 202 with
  `BusEmitAccepted` (`subscribers`: how many observers the target had at
  dispatch, absent when the signal plane cannot count them); 400 when the
  body or the channel's payload does not validate or the channel is not in
  the registry; 401; 409 when a request's `correlationId` is already
  claimed; 429 when a limit refuses it; 503 when the signal plane's broker
  is not connected — the frame is refused, never accepted and lost.

- `POST /bus/subscribe` (BusSubscribeRequest) — a long-lived SSE stream.
  The JSON body is a **subscription matrix**: `global` channels plus any
  number of `scoped` entries — one per resource scope, each naming its
  channels and optionally that scope's position — the client's `clientId`,
  and the correlation ids it still awaits (`pendingReplies`). 400 on a body
  that does not validate, an empty matrix, or a scope named twice.

The stream carries two messages (BusStreamMessage): `bus-event`, whose
`data:` line is a JSON BusFrame `{channel, correlationId?, payload,
scope?}` and whose `id:` is one of the three formats below; and `ping`,
the heartbeat, with an empty `data:` and no id. A client holds each frame
to BusFrame, and tells of one it refuses the readers its channel and scope
name, or, when they name none, its error stream
([TRANSPORT-CONTRACT.md § The transport](./TRANSPORT-CONTRACT.md#the-transport)).

No other transport is used for bus traffic. Regular HTTP is for
credentials, health, conversations, and a resource's content: its uploads
(`POST /resources`, and `POST /resources/{id}/representations` for a file added
to one), and the reads of its bytes or its description (`GET /resources/{id}`,
whose `?checksum=` or `Accept` says
[which of them](#which-representation-is-answered), and with a `Range` for
[one range of the bytes](#a-range-of-a-resources-bytes)) and of its annotations
(`GET /resources/{id}/annotations`). A conversation's are the uploads of a
message with its turn (`PUT /conversations/{conversationId}/turns/{turnId}`)
and of a text a model is given (`POST /given-texts`), and the reads of
a conversation (`GET /conversations/{conversationId}`) and of a run of one
(`GET /conversations/{conversationId}/runs/{runId}`).

## Every response

- **Errors are JSON.** Every non-2xx response, on every route, is
  `application/json` with an `ErrorResponse` body (`{error, code?, hint?}`)
  — including a path the gateway does not serve, which answers 404. Where
  such a path lies under one that takes a credential, as `/resources/{id}/x`
  does, a gateway may ask for the credential first: 401 without it.
- **The same headers on every one.**
  [`definitions/tables/gateway/response_headers.ml`](../definitions/tables/gateway/response_headers.ml)
  states each, with its value, and how an `OPTIONS` preflight is answered:
  - CORS is open and credential-less. `Access-Control-Allow-Origin: *` and
    no `Access-Control-Allow-Credentials`, since the API is bearer-only and
    no origin can ride a browser's ambient credentials. A page of another
    origin can read each header an answer is declared to carry
    (`Access-Control-Expose-Headers`), which a browser would else hide.
  - Security headers: a `Content-Security-Policy` that allows nothing, a
    `Permissions-Policy` that turns off the six features the table names,
    `nosniff`, `DENY`, `no-referrer`, and a `Strict-Transport-Security` that
    a browser honours only over HTTPS.
  - `X-Request-ID` names the request in the gateway's logs.
- **The gateway's own words.** The `error` and `hint` of each refusal the
  gateway makes itself are those
  [`definitions/tables/gateway/messages.ml`](../definitions/tables/gateway/messages.ml) states for
  its situation. A refusal it relays from the Archivist carries the
  Archivist's words.

*Held by `gateway/edge`, `gateway/spec_derived`.*

## Which representation is answered

A resource has its display and may have other representations beside it: a
smaller picture, the file it was made from, its anchored text. It also has a
description, in JSON-LD: its descriptor, which lists its representations, and
all its annotations. A read of `GET /resources/{id}`, or of its alias
`GET /api/resources/{id}`, says which of these it wants in one of two ways.

**By `checksum`.** `?checksum=` names one, by the checksum the resource's
description gives it. The read's `Accept` then says nothing.

**By `Accept`** (RFC 9110 § 12.5.1), where no `checksum` is named. So a reader
that wants the text of a PDF asks for
`application/vnd.xynolog.anchored-text+json`, in one read. Of the
representations the resource's description lists:

1. Each weighs what the `Accept` says of its media type: the `q` of the range
   closest to it, or 1 where that has none. The type itself is closer than
   `type/*`, and that than `*/*`. Of several ranges as close, the largest `q`
   counts. Media types are compared in any case, and without their parameters.
2. One that no range fits, or whose weight is 0, is not answered. The one that
   weighs most is. Of several that weigh as much, it is the one whose `rel`
   comes first in [`Representation`](../definitions/schemas/components/schemas/representation.ml)'s
   list, which begins with `display`; and of several of one `rel`, the one the
   description lists first.
3. Where none is left, the answer is a 406, and its `code`
   ([`RepresentationNotAcceptable`](../definitions/schemas/components/schemas/representation_not_acceptable.ml))
   says whether to come back:

| `code` | When |
|---|---|
| `not-yet` | The `Accept` allows an anchored text, the display is of a type whose text is derived (`textSource` in [`registry.ml`](../definitions/tables/media_types/registry.ml)), and the resource has none read from its present bytes. [W3C-SELECTORS.md § The anchored text of a resource](./W3C-SELECTORS.md#the-anchored-text-of-a-resource) names the events that tell a reader when to read again |
| `no-such-type` | Any other |

- A read with no `Accept` asks for anything, and is given the display. So is
  one whose `Accept` is empty, is not written as RFC 9110 has it, gives a range
  two weights, or asks for one subtype of every type, as `*/png` does. Several
  `Accept` lines are one list.
- **The description is given by name alone.** A read is given it whose `Accept`
  names `application/ld+json`, unless a representation weighs more: `*/*` and
  `application/*` say nothing of it, so nobody who asks for a file is given it
  unawares. Where a representation weighs as much, it is the description that is
  given, since a reader of JSON-LD asks for plain JSON as well, and the resource
  may be JSON. No representation is in that type itself, which is not among
  those a resource's files may be in
  ([`SupportedMediaType`](../definitions/schemas/components/schemas/supported_media_type.ml)).
  The resource's address is the only one the description has, and no answer
  carries a `Link` to another.
- A resource with no display, or whose display has no stored bytes, has no
  content. A read of it is given the description if its `Accept` names it, and
  else a 404.
- An anchored text is answered as any other representation is. One that says
  its reader found no text is a 200.
- Every 200 and 206 says which representation it is, in
  `Content-Location: ?checksum=<checksum>`: the same address with that
  `checksum`. Where the display has the same bytes as another file, that
  address answers them as the display. The description is no representation, and
  says nothing there. It has no ranges: a `Range` is ignored, and the whole
  answered.
- What a `checksum` names does not change, so the reader's own cache may keep
  it (`Cache-Control: private, max-age=31536000, immutable`). What
  an `Accept` chooses may be another representation by the next read, or another
  description, so its 200 and 206 say `private, no-cache`, and `Vary: Accept`.
- A browser sends an `Accept` of its own, and for a page it prefers HTML: of a
  PDF made from a web page, it would be given the web page. So an address made
  for a browser to follow names a `checksum`, as
  [one that opens a file](#an-address-that-opens-one-file) does. No such address
  opens a description.
- The Archivist chooses. The gateway hands it every `Accept` line of the read,
  and passes its 200, 206 or 406 on as it comes, with its `Content-Location`
  and `Vary`. The gateway adds the `Cache-Control` to a 200 or a 206.

[`definitions/tables/archivist/accept_cases.ml`](../definitions/tables/archivist/accept_cases.ml)
is reads and their answers, what each browser sends among them.

*Held by `archivist/choice`, `archivist/representations`, `gateway/content`.*

## A range of a resource's bytes

A read of a resource's bytes, by `GET /resources/{id}` or by its alias
`GET /api/resources/{id}`, may ask for one range of them with a `Range`
(RFC 9110 § 14). So a player begins before it holds a recording whole, and
goes to any place in it.

One range is written `bytes=<first>-<last>`, with `<last>` not before
`<first>`; `bytes=<first>-`, for every byte from `<first>` on; or
`bytes=-<count>`, for the last `<count>`. The first byte is 0. A number is
decimal digits, however many, and the unit's name may be in any case. Of a
representation that holds `<length>` bytes, the first row that fits a read
says its answer:

| The read | Its answer |
|---|---|
| It carries no `Range` | 200, the whole |
| It carries an `If-Range` too | 200, the whole |
| `<length>` is 0 | 200, the whole |
| Its `Range` is not one range so written: several ranges, another unit, or a space in it, for example | 200, the whole |
| `<first>` is `<length>` or more, or `<count>` is 0 | 416, with `Content-Range: bytes */<length>` |
| Any other | 206, the bytes asked for, as many as there are, with `Content-Range: bytes <from>-<to>/<length>`: the first byte sent, and the last |

- Every 200 and 206 says how many bytes it carries (`Content-Length`) and
  that a range may be asked for (`Accept-Ranges: bytes`). A 206 carries
  every header its 200 would.
- No answer carries a validator (an `ETag` or a `Last-Modified`), so no
  `If-Range` can match.
- A read that names no `checksum` may be given a range of another
  representation, or of new content, the next time. A reader that joins ranges
  names the representation by its `checksum`, so that once the resource is
  given new content, the next range is a 404. But the file is served as it
  is, whatever `checksum` was recorded for it, so if somebody changes it,
  what is joined may be part old and part new. A reader that has to be sure
  hashes the whole and compares it with the `checksum`.
- Not every media player reports a refusal: Apple's stalls, and Safari's
  asks again at once and goes on asking. So a client that plays a recording
  follows the resource's `yield:updated`, and gives its player the address
  of the new content.
- A read that would be refused whole is refused whatever range it asks for:
  401 without a credential the route takes, 404 where there is no such
  resource or representation, 406 where its `Accept` allows none, and so for
  each other refusal.
- The Archivist cuts the range, and reads only the range from the file
  ([ARCHIVIST.md](./ARCHIVIST.md)). The gateway hands it `Range` and
  `If-Range` as they came, and passes its 200, 206 or 416 on as it comes,
  until the reader has it all or has left.

*Held by `gateway/content`, `gateway/archivist_waits`, `archivist/resources`,
`archivist/representations`.*

## An address that opens one file

An `<img>`, a media player, PDF.js and a download link are given an address
and nothing else, so none of them can send a bearer token. A client asks
`POST /api/tokens/media` for a media token, naming a resource and the
`checksum` of one of its files, and gives them the address

```
/api/resources/{id}?checksum=<checksum>&token=<token>
```

under its own base URL.
[`definitions/tables/gateway/media_token.ml`](../definitions/tables/gateway/media_token.ml)
states what the token is and how long it lives (`lifetimeSeconds`).

- It opens the one file, whole or by range, and nothing else. A read that
  names another `checksum` than the token's, or none, is a 401
  (`refused-media-token`), even where a bearer token comes beside it, and
  the Archivist is not asked. A read of another resource is a 401 too, though
  it holds the same bytes.
- The gateway asks the Archivist nothing to mint one, so there is a token for
  a file the resource does not have. What it opens is a 404, as it is once
  the file is replaced or removed.
- The answer says how long the token lives (`expiresInSeconds`), and not when
  it ends, so that a client whose clock is wrong asks for the next in time. A
  read begun before it ends is answered whole. The next is a 401, and not
  every player reports one, so a client gives its player a new address before
  the old one ends.
- Whoever holds the address can read the file until then: nobody is asked who
  they are. Signing out does not end it, and neither does losing access.
  Taking its key out of the gateway's `JWT_SECRET` ring does, with every other
  token that key signed.

*Held by `gateway/tokens`, `gateway/content` and `gateway/boot`, and by
`sdk/wire/media-url` for the address a client makes. That a client gives its
player a new one in time is held by no case.*

## Limits

The numbers live in the spec, not here:

| Limit | Where | Past it |
|---|---|---|
| A JSON request body | each operation's `x-xynolog-limits.maxBodyBytes` | 413, unread when its Content-Length says so |
| Scopes on one connection | `BusSubscribeRequest.scoped.maxItems` | 400 |
| Pending replies named on subscribe | `BusSubscribeRequest.pendingReplies.maxItems` | 400 |
| Unanswered requests per client | the same `maxItems` | 429 `unanswered-requests` on the next emit; `Retry-After` is when the oldest expires |
| Streams one principal holds, across replicas | `/bus/subscribe` `x-xynolog-limits.streamsPerPrincipal` | 429 `streams` |
| How long a stream is counted against its principal without word from its replica: each replica renews the count of each stream it holds every `heartbeatSeconds` | `/bus/subscribe` `x-xynolog-limits.streamLeaseSeconds` | the stream is no longer counted, so a replica that stopped frees its streams' counts |
| Emits one principal makes, per gateway process | `/bus/emit` `x-xynolog-limits.emitsPerPrincipal` (a rate and a burst) | 429 `emit-rate` |
| Bytes queued for all of one gateway's streams | GatewayConfig `capacity.queuedBytes` | 503 `capacity` on the next `/bus/subscribe` |
| Connections one gateway holds open | GatewayConfig `capacity.connections` | the connection is closed unanswered |
| How long a request's head may take to come whole: a connection's first, from its opening; any other, from its first byte | the document's `x-xynolog-limits.requestHeadSeconds` | the connection is closed with nothing written to it |
| How long a connection is kept after an answer for its next request to begin, longer than clients commonly keep an idle connection pooled, so the gateway never closes one a client may still reuse | the document's `x-xynolog-limits.idleConnectionSeconds` | the connection is closed with nothing written to it |
| How long a claim lasts unanswered | `/bus/emit` `x-xynolog-limits.claimSeconds` | the claim expires; its reply is no longer routed |
| How long a reply is retained | `/bus/subscribe` `x-xynolog-limits.replyRetentionSeconds` | `pendingReplies` no longer recovers it |
| Heartbeat interval | `x-xynolog-limits.heartbeatSeconds` | — |
| Bytes written to a connection and not yet taken | `x-xynolog-limits.pendingWriteBytes` | the connection is closed |
| Live frames arriving before the catch-up ends | `x-xynolog-limits.replayBufferEvents` | the connection is closed |
| How old the issuer's key set may be | `bearerAuth` `x-xynolog-limits.keySetMaxAgeSeconds` | it is fetched again before an issuer token is verified |
| How soon the key set is fetched again, for a key id it lacks or after a fetch that failed | `bearerAuth` `x-xynolog-limits.keyRefetchCooldownSeconds` | until then a token that needs the fetch is refused 401 |
| How long one fetch of the key set may take, discovery included | `bearerAuth` `x-xynolog-limits.keyFetchDeadlineSeconds` | the fetch has failed; the tokens waiting on it are refused 401 |
| Requests one holder has had refused, per gateway process: the holder a refused token names, unverified, or one count for every request that names none | `bearerAuth` `x-xynolog-limits.refusalBurst` at once, `refusalsPerSecond` after; `refusalHolders` holders counted | 429 `refusal-rate`, which a client that can renew its token takes as its 401 |

A closed connection is not an error the client handles: it reopens its
stream with each scope's position and its `pendingReplies`, and loses
nothing either covers.

A limit on a principal does not ask whether it is a person or an agent. It
states a baseline and a coefficient per role, and a role changes the
coefficient whoever holds it: `xynolog-service` is unlimited. A refusal by a limit names it in the body's `code` and says in
`Retry-After` how many seconds to wait; a client waits at least that long.
One code is not a wait: `refusal-rate` answers only a request whose token
has already been refused, and a client that can renew its token renews it
and sends the request again at once
([TRANSPORT-CONTRACT.md § A refused credential](./TRANSPORT-CONTRACT.md#a-refused-credential)).

*Held by `gateway/spec_derived`, `gateway/emit`, `gateway/principal_limits`, `gateway/refusals`, `gateway/capacity`, `gateway/bounds`, `gateway/replicas`, `sdk/wire/emit-rate-limited`, `sdk/wire/stream-rate-limited`.*

## Authentication and authorization

Both routes require a valid JWT (`Authorization: Bearer …`); the
`bearerAuth` scheme in the spec is the claims contract.

- 401: token missing, malformed, expired, or signed with a key the
  gateway does not recognise. The `WWW-Authenticate` challenge names the
  resource metadata, with `error="invalid_token"` when a token was
  presented and refused (`challenges` in
  [`definitions/tables/gateway/messages.ml`](../definitions/tables/gateway/messages.ml)). With no
  token, the body's `hint` names the header to send. A refused token is
  told only that it was refused (`refused-token`, and `refused-media-token`
  for a media token): why it did not verify is in the gateway's log, not
  the reply. A verified token that lacks the role an operation requires is
  told which role.
- 403: an emit on a channel only a role's holders may emit, by a principal
  whose token does not carry the role (`emit-forbidden` in
  [`definitions/tables/gateway/messages.ml`](../definitions/tables/gateway/messages.ml); the bus registry's `mayEmit`).
  No other route
  answers 403: every authenticated principal may subscribe to every
  broadcast channel. See "Known gaps".

The gateway stamps `_userId` (the verified principal's DID) onto every
emitted payload, over anything the caller wrote there: the `stamps` of
[`definitions/tables/bus/registry.ml`](../definitions/tables/bus/registry.ml). This is the contract's identity rule; the gateway
is its mechanism over HTTP.

*Held by `gateway/tokens`, `gateway/edge`, `gateway/emit`.*

## The gateway

**The gateway reads one document, named by its `--config` flag,** a
[`GatewayConfig`](../definitions/schemas/gateway/gateway_config.ml), and defaults nothing. Started without
`--config`, with a path that names no file or no JSON, with a document the schema refuses, or
without a variable the document names or its service account, it writes the refusal
[`definitions/tables/service_environment/boot_refusals.ml`](../definitions/tables/service_environment/boot_refusals.ml) states to stderr and exits with
status 1 before it serves.
*Held by `gateway/boot`.*

### POST /bus/emit

- **Schema validation.** Every inbound payload is validated against the
  schema the registry names for its channel
  ([definitions/tables/bus/registry.ml](../definitions/tables/bus/registry.ml)): a
  channel with a named schema must match it, or 400; a channel the
  registry gives no schema is not validated; a channel not in the registry
  is a 400.
- **A refusal says what is wrong.** The `400` for a payload that does not
  match gives each fault by its place in the payload
  (`invalid-payload` in
  [definitions/tables/gateway/messages.ml](../definitions/tables/gateway/messages.ml)).
  A member that is missing, or that its object may not have, is a fault of the
  object, given at the object's place, and it names the member.
- **A payload that may have several shapes is told what is wrong with the one
  it says it has,** and not that it has none of them. Where the schema's
  `discriminator` names a member, an object says which by that member: a
  `job:create`'s `job` is a `mark` job or a `yield` job by its `jobType`, and a
  `mark` job's `params` are told apart in turn by their `motivation`, and a
  `yield` job's by what it `yields`. If the
  member is missing, that is the one fault, as a missing member's is given; if
  it says none of the shapes, the one fault is at the member. Any other value
  says which by what it is and holds. Its JSON type rules out a shape of
  another type; a member it has rules out a shape without that member, where
  another shape has it; and what a member holds rules out a shape that refuses
  it, where another shape takes it. So an annotation's `body` is one body or a
  list of them, a `result` with `found` is no decline, and a gathered
  context's `focus` whose `kind` is `resource` is no annotation's. The value
  has the one shape that is left. Where none is left, or several, the one
  fault is that it has none of them, at its own place.
- **Ids.** Each kind of id is a schema whose pattern is the rule a value of
  that kind is held to
  ([definitions/tables/identifiers/kinds.ml](../definitions/tables/identifiers/kinds.ml)).
  A resource's, an annotation's and a job's id is a name: 1 to 128 letters,
  digits, `_` and `-`, never a URI or a path. So is the id of a turn, a run
  or a tool call of a conversation, and a conversation's own, which has no
  capital and is no name Windows refuses for a folder
  ([ARCHIVIST.md](ARCHIVIST.md#identifiers-and-shards)). Whoever did something
  is named by a DID, and a knowledge base by
  its did:web. Every property that carries an id refers to its kind, so a payload carrying anything else
  fails the validation above and is refused 400. A `scope` is a resource's id and is held to the same rule,
  on an emit and in each `scoped` entry of a subscription; so are an
  annotation target's `source`, a reference body's `source`, and a
  description's `wasDerivedFrom`. The compiler's identifier rules
  (`compiler/lib/identifiers_rules.ml`, `make validate`) hold the spec to it: a
  property named for an id that refers to no kind, and a case the rule
  does not agree with, fail them. The gateway is held to it by its suite,
  which sends every string the table says a kind accepts and every one it
  refuses: in a payload and as a `scope` (`gateway/emit`), in a
  subscription's `scoped` entry (`gateway/stream`), to
  `POST /api/tokens/media` (`gateway/tokens`), and in the path of
  a resource's routes, where
  what is not an id names no resource and is a 404
  (`gateway/content`).
- **Claims.** A registry operation's request carrying a `correlationId`
  claims that id for its `clientId` and the verified principal before it
  is published — `clientId` is required then (400 without it). The claim
  is what routes the reply: a frame on a correlated channel reaches only
  connections subscribed under the same `clientId` by the same principal.
  A live id claimed twice is refused (409); a client with as many
  unanswered requests as `pendingReplies` may name is refused (429). A
  claim is released by its first reply, or expires after `claimSeconds`.
  Claims live in a table every gateway replica on one broker shares, so a
  reply reaches its requester whichever replica each is connected to.
- **The count.** `subscribers` is how many connections the frame's channel
  and scope reached. A broker plane cannot count them, so there it is
  absent, except for a request that reached none (below), where it is 0.
- **Profile.** When the channel is one whose registry `effect` writes and
  the principal's token carries `name`, a person's or an agent's, the
  gateway also publishes `principal:profile` `{_userId, name}` — how the
  record learns what a principal is called. Nobody else may emit
  `principal:profile`: an emit of it is refused (400), whoever sends it.
- **An unanswerable request fails fast.** When an operation's request
  with a `correlationId` reaches no observer, the gateway publishes the
  operation's own failure channel with the request's fields,
  `code: "peer-unavailable"` and a message, to the requester only. It
  does so on either plane: the in-process plane counts the zero, and a
  broker answers a request nothing subscribes to with its own
  no-responders status. Every subscription on a request's subject is some
  replica's client stream, so on a broker the zero holds across replicas.
- **A broker that is down refuses.** While the signal plane's broker is
  not connected an emit is refused 503, never accepted and lost.

*Held by `gateway/emit`, `gateway/replicas`, `gateway/outage`, `sdk/wire/request-unanswerable`.*

### POST /bus/subscribe

- **What reaches which connection.** An unscoped frame reaches the
  connections whose `global` list names its channel. A scoped frame
  reaches only the connections holding that scope, and arrives tagged with
  it. A correlated frame reaches only the connections of the `clientId`
  and principal that claimed its id.
- **One connection, many scopes.** One stream holds global channels and
  any number of scopes at once; each scope's frames arrive under its own
  tag, and each scope resumes on its own.
- **Presence.** Opening a stream publishes `session:joined` and closing it
  `session:left`, each `{participant, connectionId}` — the principal's DID
  and a per-connection id, since one person with two tabs is two
  connections.
- **Heartbeat.** A `ping` follows the catch-up at once, then one every
  `heartbeatSeconds`.
- **What the first message says.** A stream sends nothing until its
  subscription is held wherever frames are routed, across replicas. So a
  frame published after a stream's first message is carried by it,
  through whichever replica it was emitted.

*Held by `gateway/stream`, `gateway/replicas`.*

#### Event id and resumption

Every frame on the stream carries an `id:` of one of three formats, and
the format is the frame's delivery class
([TRANSPORT-CONTRACT.md § Delivery](./TRANSPORT-CONTRACT.md#delivery)):

| Format | Spec pattern | Class | What it is |
|---|---|---|---|
| `p-<scope>-<seq>` | `PersistedEventId` | positioned | An event of the record, delivered on its resource's scope, or the `bus:resume-gap` that stands for every event up to that one. `<scope>` is the resource id, `<seq>` its `metadata.sequenceNumber`. The same on every connection. |
| `e-<channel>:<correlationId>` | `ReplyEventId` | correlated | A frame carrying a `correlationId`. The same on every connection it reaches, and when it is sent again. |
| `e-<publishId>` | `EphemeralEventId` | passing | Any other frame. Given once, when the frame is published: the same on every connection that carries it, through every replica. |

The persisted format is used exactly when the frame carries a `scope` and
its payload a `metadata.sequenceNumber`, as
[`definitions/tables/bus/event_id_cases.ml`](../definitions/tables/bus/event_id_cases.ml) states
case by case.

Resumption is **per scope**. A client tracks the last `p-*` id it
delivered on each scope and sends each as `lastEventId` on that scope's
entry in the subscribe body. There is no `Last-Event-ID` header. Each
scoped entry is answered on its own:

1. **It carries a `lastEventId`** that parses, and whose embedded scope is
   the entry's `scope`. The gateway reads the record for that scope's
   events with `sequenceNumber > <seq>`, filtered to the entry's
   `channels`, and replays them before the live tail.
2. **It carries one that replay cannot cover.** The gateway emits
   `bus:resume-gap` carrying the entry's scope, the `lastEventId` it was
   given, and a reason: `unparseable-last-event-id`, `scope-mismatch`,
   `retention-exceeded` or `query-error`.
3. **It carries none**, because the client has been given no position on
   that scope. The gateway tells it where the scope begins on this stream:
   it reads the number of the resource's last event and emits
   `bus:resume-gap` for `no-last-event-id`, on the scope, under the id
   `p-<scope>-<seq>` of that number. The gap stands for every event up to
   that one, so the client asks again for what it holds of the scope
   ([CACHE-SEMANTICS.md § B13](./CACHE-SEMANTICS.md#b13--a-stream-that-reopens)),
   and the id is the scope's `lastEventId` from then on. If the record
   cannot be read, the gap is for `query-error` and gives no position.

An event recorded before a stream carried its scope is told of by nothing
else: the client may have been answered before it, and no earlier stream
carried it. So silence would read as "nothing was missed".

A live event that arrives before the gap is written is delivered after it,
and the gap then stands just before that event. So every event of the scope
is one the gap stands for or one that follows it on the stream.

**The order on the stream** is fixed: for each scoped entry, in the order
the entries were sent, its replay or its gap (for `retention-exceeded`, the
gap, then the replay of what the record still holds); then every retained
reply `pendingReplies` names; then the live frames that arrived meanwhile,
less any event that a replay already delivered or a gap stands for; then
the live tail. The first `ping` follows the catch-up.

*Held by `gateway/stream`, `gateway/bounds`, `sdk/wire/resumption`.*

### Correlated-reply retention

A reply is published once. So that a requester whose stream is down at
that moment still receives it, the gateway retains the reply to every
claimed request for `replyRetentionSeconds`, keyed by its `correlationId`,
and sends it again to a stream that names the id in `pendingReplies` —
under the same `e-<channel>:<correlationId>` id, so a copy that also
arrived live is recognised. Only the client and principal that made the
request can recover it, and recovery returns the first reply.

Under the NATS signal plane, claims and retained replies live in the
broker's key-value tables, which every replica shares: a stream reopened
on another replica, or on a restarted one, recovers the same replies.
Under the in-process plane they live in the one gateway process, and a
restart loses them. A reply older than the retention window is not
recovered; its request has timed out long before.

*Held by `gateway/stream`, `gateway/replicas`, `sdk/wire/pending-replies`.*

## The client

What a client does so that the contract holds over a connection that can
drop. The timing named here is
[`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml).

### Connection lifecycle

A client's stream is in one of the states of
[`definitions/tables/client/connection_states.ml`](../definitions/tables/client/connection_states.ml),
which says what each means and the states it can move to, and no other
move is reported. Each is a value of
[`ConnectionState`](../definitions/schemas/client/types/connection_state.ml).

`open` is reported only once the subscribe response is streaming, never
while the request is pending: a request waits on this state before it is
sent.

*Held by `sdk/wire/outage`, `sdk/wire/unauthenticated`, `sdk/wire/attach-gate`, `sdk/typescript/http-transport/src/transport/__tests__/actor-state-unit.test.ts`.*

### Reconnect discipline

**After a drop** — the stream ended, or a connect was refused or failed:

- A connect the gateway has not answered within `streamOpenTimeoutMs` has
  failed. The answer is its status and headers: once the stream is open, it
  may carry nothing for as long as nothing happens.
  *Held by `sdk/typescript/http-transport/src/transport/__tests__/actor-state-unit.test.ts`, `sdk/python/sdk/tests/test_http_transport.py`, `sdk/go/stream_test.go`, `sdk/rust/http-transport/tests/stream.rs`, `sdk/kotlin/sdk/src/test/kotlin/xynolog/http/HttpTransportTest.kt`.*
- The client opens its stream again on an equal-jitter exponential
  backoff: a wait in [cap/2, cap], where cap is `reconnectMs` doubled per
  failure up to `maxReconnectMs`, and a successful open resets it. A
  refusal's `Retry-After` is a floor on the wait.
  *Held by `sdk/wire/outage`, `sdk/wire/stream-rate-limited`.*
- It sends each scope's `lastEventId` and the `pendingReplies` it still
  awaits.
  *Held by `sdk/wire/resumption`, `sdk/wire/pending-replies`.*
- A refused connect is reported on the error stream, with its status and
  code. A connection that failed without an answer is not: it is a state.
  *Held by `sdk/wire/stream-rate-limited`, `sdk/wire/outage`.*
- A refused connect says the gateway's words, its body's `error`, after its
  status. Its body is read within `httpRequestTimeoutMs`, as any refusal's
  is: a body not read by then is the refusal with none of the gateway's
  words.
  *Held by `sdk/typescript/http-transport/src/transport/__tests__/actor-state-unit.test.ts`, `sdk/python/sdk/tests/test_http_transport.py`, `sdk/go/stream_test.go`, `sdk/rust/http-transport/tests/stream.rs`, `sdk/kotlin/sdk/src/test/kotlin/xynolog/http/HttpTransportTest.kt`.*
- **A refused credential is not retried**: a 401, or a 429 whose `code` is
  `refusal-rate`. The refused token is remembered and never sent again; the
  client is `unauthenticated` and checks, every `reconnectMs` and with no
  request, whether it has been given a different one. A client with a way
  to renew its token tries it once per outage before it waits, and tells it
  the token refused
  ([TRANSPORT-CONTRACT.md § A refused credential](./TRANSPORT-CONTRACT.md#a-refused-credential)). The same
  rule keeps a client with no token from sending a request at all.
  *Held by `sdk/wire/unauthenticated`, `sdk/wire/stream-credential-renewed`, `sdk/wire/stream-credential-limit-renewed`, `sdk/typescript/http-transport/src/transport/__tests__/actor-state-unit.test.ts`.*

**A changed subscription** — a scope taken or let go — is a **handoff**:

- The client opens a new stream with the changed matrix and, only once it
  is open, retires the old one. Nothing is missed: a scope that has a
  position resumes from it, and one that has none is told where it begins
  ([above](#event-id-and-resumption)). The state stays `open`.
  *Held by `sdk/wire/subscribe-matrix`, `sdk/wire/passing-across-handoff`.*
- Additions are gathered for `reconnectDebounceMs`, so several arriving
  together are one handoff. A removal waits `lazyRemoveMs`: it only
  narrows what is delivered, and a client that brushes past scopes would
  otherwise reopen its stream at each.
  *Held by `sdk/wire/subscribe-matrix`.*
- A handoff whose connect fails is tried again, on the backoff, while the
  old stream stays live and the state stays `open`. The live stream ending
  while a handoff's connect is in flight is a drop, and that connect is
  its recovery.
  *Held by `sdk/typescript/http-transport/src/transport/__tests__/actor-state-unit.test.ts`.*
- A client holds at most one live stream, one connecting, and one
  retiring, however fast its subscription changes: a principal's stream
  limit counts them.
  *Held by no case.*

### Abort discipline

Aborting a connection discards whatever it has received and not yet read.
So a connection is retired by **drain**, never by an abort at the moment
of handoff: the old stream keeps being read for `lingerMs` after the new
one opens, and is closed then. An abort is for a caller cancelling its own
request, and for teardown, where nobody remains to receive the bytes.

An event written to any live connection is delivered exactly once,
wherever a handoff or a reopening lands relative to it.

*Held by `sdk/wire/overlap-dedup`, `sdk/typescript/http-transport/src/transport/__tests__/actor-liveness.property.test.ts`.*

### Delivering a frame once

While the old stream drains, both streams carry the same live frames, and
a new stream's replay can repeat what the old one already carried. The
client delivers a frame only if its id is not among the last
`seenEventIdsCount` it delivered.

- A positioned frame (`p-*`) is delivered once.
  *Held by `sdk/wire/dedup-window`.*
- A correlated frame (`e-<channel>:<correlationId>`) is delivered once.
  *Held by `sdk/wire/overlap-dedup`.*
- A passing frame (`e-<publishId>`) is delivered once.
  *Held by `sdk/wire/passing-across-handoff`.*
- A frame the client refuses is told of once, by the same rule: to its
  readers, or on the error stream when it names none
  ([TRANSPORT-CONTRACT.md](./TRANSPORT-CONTRACT.md)).
  *Held by `sdk/wire/refused-across-handoff`, for one that names no reader.*

### Requests

`httpRequestTimeoutMs` is the deadline of each request its entry in
[`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml) names. The stream's open
(§ Reconnect discipline) and an emit (§ Emitting) have deadlines of their
own.

- A request the gateway never answers fails at `httpRequestTimeoutMs`, as
  one that got no answer, and is not made again. A read whose connection
  failed, or closed before any response came, is not that: it is sent once
  more ([TRANSPORT-CONTRACT.md § Failures](./TRANSPORT-CONTRACT.md#failures)).
  *Held by `definitions/tables/client/clock_cases.ml`.*

### An agent's sign-in

An agent signs in once, with its account's `serviceToken`: one grant of the
account's token at its issuer, unless the `serviceToken` already holds one, and
one `GET /api/users/me` with that token, whose answer's `did` is the agent's
DID ([WORKER-SERVICE.md G1](./WORKER-SERVICE.md#the-agent)). Neither is made
again. A naming request that got no answer is not sent once more, and one
whose token is refused is not sent again with a renewed one:
[TRANSPORT-CONTRACT.md § Failures](./TRANSPORT-CONTRACT.md#failures) and
[§ A refused credential](./TRANSPORT-CONTRACT.md#a-refused-credential) are a
signed-in client's, and the sign-in is how a client comes to be signed in.
Whatever fails the sign-in is thrown to its caller, and starting it again is
the caller's: a Worker service starts that knowledge base again
([WORKER-SERVICE.md R3](./WORKER-SERVICE.md#knowledge-bases)), and the
Archivist ends with status 1
([ARCHIVIST.md § Boot and shutdown](./ARCHIVIST.md#boot-and-shutdown)).

- An issuer that refuses the grant is asked once, and the gateway is not
  asked. A gateway that refuses the naming request, or cannot be reached, is
  asked once, after one grant.
  *Held by `definitions/tables/client/clock_cases.ml`.*

An account has one token in a process. A service that signs its agent in and
asks another service as the same account, as the Smelter asks the Archivist,
makes both with one `serviceToken`. What has that token renewed, because it was
refused or has fallen due, names it, as
[TRANSPORT-CONTRACT.md § A refused credential](./TRANSPORT-CONTRACT.md#a-refused-credential)
says: naming a token already renewed gives the one held, and makes no grant.

- An agent and another client made with one `serviceToken` sign in on one
  grant. A token that falls due, or that both are refused, is renewed for both
  by one grant, whether they name it at once or one after the other.
  *Held by `definitions/tables/client/clock_cases.ml`.*

### Emitting

- An emit carries the client's `clientId`, and its `scope` and
  `correlationId` on the request's envelope, beside the payload.
  *Held by `sdk/wire/emit-counted`, `sdk/wire/request-reply`.*
- An emit carries an `Idempotency-Key` header of the client's making: a new
  key for each emit, and the same on every attempt at it, the one sent
  again with a renewed credential too
  ([`definitions/gateway/paths/emit_on_bus.ml`](../definitions/gateway/paths/emit_on_bus.ml)).
  *Held by `sdk/wire/emit-keyed`, `sdk/wire/emit-credential-renewed`.*
- Each attempt has a deadline of `emitTimeoutMs`. An attempt refused with a
  status the `boot` rule retries
  ([`definitions/tables/retry/rules.ml`](../definitions/tables/retry/rules.ml)), or
  unanswered at its deadline, is made again inside `emitRetry`, no sooner
  than a refusal's `Retry-After`; any other refusal is final.
  *Held by `sdk/wire/emit-rate-limited`, `sdk/wire/emit-budget-spent`, `sdk/wire/emit-refused`, `sdk/wire/unreachable`.*
- An attempt whose answer was lost, its connection closed before the answer
  reached the client, is made again inside `emitRetry` with the emit's key
  and the body it was first sent with. The gateway answers it as it answered
  the first, status and body, so a request whose emit was accepted resolves
  with its reply however many attempts its emit took.
  *Held by `sdk/wire/emit-answer-lost`.*
- An attempt whose credential is refused (a 401, or a 429 `refusal-rate`)
  is neither of those: the token is renewed once and the emit sent again
  with it, outside `emitRetry`
  ([TRANSPORT-CONTRACT.md § A refused credential](./TRANSPORT-CONTRACT.md#a-refused-credential)).
  *Held by `sdk/wire/emit-credential-renewed`, `sdk/wire/emit-credential-limit-renewed`, `sdk/wire/emit-credential-refused-twice`.*
- The emit sent again with a renewed credential starts a fresh `emitRetry`
  budget: the attempts made before the renewal are not counted against it,
  and its backoff begins again at `initialDelayMs`. An emit's attempts span
  at most two budgets, the one before the renewal and the one after.
  *Held by `sdk/wire/emit-budget-renewed`.*

## Wire framing and client parser obligations

The stream is plain `text/event-stream`. Each frame is written as:

```
event: bus-event
id: <its id>
data: <the frame, as JSON: {channel, correlationId?, payload, scope?}>
<blank line>
```

and the heartbeat as:

```
event: ping
data:
<blank line>
```

There is no compression and no chunked-JSON framing: `data:` is always
exactly one line, followed by one terminating blank line. A client ignores
an `event` it does not know. A frame carries what BusFrame names and
nothing more, and a client refuses one that carries more, as it refuses
one that lacks what BusFrame requires; a `data` line that names no
channel, one that is no JSON among them, is told to its error stream, and
the stream goes on
([TRANSPORT-CONTRACT.md § The transport](./TRANSPORT-CONTRACT.md#the-transport)).

**A parser holds its state across reads.** One frame can span many reads
of the connection (a reply carrying a resource and its annotations runs to
megabytes), and a read can end anywhere: inside a line, between a line and
its blank line, inside a character. A parser that resets per read drops
every frame that spans two.

*Held by `sdk/wire/chunked-stream`.*

## Channels and scope

A client subscribes globally to the channels every client hears and to an
operation's reply channels, and per resource to the channels a scope
carries. Both sets are the registry's `audience`, generated into
`BRIDGED_CHANNELS` and `RESOURCE_SCOPED_CHANNELS` (`@xynolog/core`), and
they are disjoint: a channel in both would reach a client twice, under two
ids.

*Held by `sdk/typescript/core/src/__tests__/bus-invariants.test.ts`.*

A transport is always given its global channels, and assumes none of its
own: a full client gives it `BRIDGED_CHANNELS`. A client that awaits only
some operations may name only their reply channels in `global`. A request whose reply channels its stream does not
name fails at once (the contract's `unsubscribed`).

*Held by `sdk/wire/request-unsubscribed`.*

## Known gaps

### No channel-level authorization

Any authenticated principal who subscribes to a broadcast channel receives
everything on it; only correlated replies are routed to their requester.
A handler may enforce authorization in its own body, by reading `_userId`,
but `/bus/subscribe` does not filter. A real limitation for any deployment
with more than one tenant.

## Where the code lives

- `images/packages/rust/gateway-routes/src/routes/bus.rs`,
  `images/packages/rust/gateway-routes/src/routes/stream.rs` — the `/bus/emit` and `/bus/subscribe` routes.
- `definitions/tables/bus/registry.ml` — the authority: channels, payloads,
  operations.
- `sdk/typescript/http-transport/src/transport/http-transport.ts` — the
  reference client's `ITransport`.
- `sdk/typescript/http-transport/src/transport/actor-state-unit.ts` — its
  stream: the reader, the reconnect and handoff logic, the subscription
  matrix.
- `sdk/typescript/core/src/bus.ts` — `Bus.request`.
- `sdk/rust/http-transport/src/transport.rs` — the Rust client's
  `Transport`, and `actor.rs`, its stream.
- `sdk/rust/sdk/src/bus.rs` — its bus request.
- `sdk/python/sdk/src/xynolog/http/transport.py` — the Python client's
  `Transport`, and `stream.py`, its stream.
- `sdk/python/sdk/src/xynolog/bus.py` — its bus request.
