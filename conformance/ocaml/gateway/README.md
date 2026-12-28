# Gateway conformance suite

A black-box suite for the gateway. It starts gateway processes, talks to them
over HTTP, and checks what they answer against the protocol as `specs/`
states it, the OpenAPI document and the bus registry, and against
[contract/TRANSPORT-HTTP.md](../../../contract/TRANSPORT-HTTP.md) for the
semantics a schema cannot hold.

The suite imports nothing from a gateway. What names one is `gateway` in the
run's [implementations file](../../README.md#implementation-manifest).
Xynolog's names the Rust gateway's binary, built in the consumer repository.

## The world around a gateway

The harness plays the world around a gateway
([harness/world.ml](../harness/world.ml)):

- the trusted issuer ([harness/issuer.ml](../harness/issuer.ml)), which
  serves discovery, keys and the client-credentials grant, and signs with the
  protocol-local fixture issuer;
- a stand-in Archivist
  ([harness/archivist_standin.ml](../harness/archivist_standin.ml)), held to
  the Archivist's spec. It answers a repeated upload by its principal and
  key, as the Archivist does;
- a broker ([harness/nats.ml](../harness/nats.ml)), a real `nats-server` from
  `PATH`. A case can make it require credentials, take it down and bring it
  back;
- a proxy ([harness/proxy.ml](../harness/proxy.ml)) that can stall a
  connection to the broker;
- an OTLP receiver ([harness/otlp.ml](../harness/otlp.ml)).

**Every case runs on each signal plane**, in-process and NATS. The
exceptions are the cases that need a broker and the ones that do not depend
on the plane:

- the cases that need a broker are replicas, a broker outage, and what the
  broker holds;
- the cases that do not depend on the plane are the slow heartbeat, reply
  retention, the connection wait, key rotation, the key fetch, and knowledge
  bases configured another way.

Each file's cases share a world on each plane, made by its first case.

**Every response and every stream is held to its declaration**, and a
violation fails the case whatever it was about:

- **Responses.** A reply's status must be declared for its route, and its
  body and headers must match the declaration
  ([harness/call.ml](../harness/call.ml)). No error body may carry a stack
  frame, a source path or a secret's name.
- **Streams.** Every stream must come as `text/event-stream`. Every message
  on it must be a `BusStreamMessage`, with the id its frame calls for
  ([harness/bus_stream.ml](../harness/bus_stream.ml), held to
  [`definitions/tables/bus/event_id_cases.ml`](../../../definitions/tables/bus/event_id_cases.ml) by
  a census gate).
- **What the gateway asks the Archivist.** Every request must be an
  operation the Archivist's spec declares, with the parameters that
  operation requires, each within its schema.
- **What the stand-in answers.** Every reply the stand-in Archivist gives
  must match its declaration.

**A gateway is given its settings as the protocol's configuration
document**,
[`GatewayConfig`](../../../definitions/schemas/gateway/gateway_config.ml), at the
path its `--config` flag names. The document is held to its schema before
the gateway starts. The harness refuses to start a gateway with an
environment variable that
[`definitions/tables/service_environment/variables.ml`](../../../definitions/tables/service_environment/variables.ml)
does not list for it and the document does not name. That way no case can
lean on a variable the spec does not state.

## What it checks

- **Derived from the spec** ([`spec_derived.ml`](spec_derived.ml)). A route
  added to the spec is covered without a new case. The suite checks:
  - every declared operation, probed without a credential, with another
    scheme before its body is read, and with a bad credential, with the
    challenge exact;
  - every public operation, answered as declared and without a challenge;
  - every JSON request body, refused when it does not validate;
  - every request limit, enforced at its bound and not below it;
  - an undeclared path, or an undeclared method on a declared one, answered
    404 with an `ErrorResponse`.
- **Hand-written**, each case citing the text it checks:
  - credentials, under the bearer and media-token schemes
    ([`tokens.ml`](tokens.ml)), and the person and agent cases of
    [`definitions/tables/principals/cases.ml`](../../../definitions/tables/principals/cases.ml),
    each named exactly by a running gateway;
  - the issuer's key set: the deadline on a fetch, and one fetch per
    cooldown when a fetch fails ([`issuer.ml`](issuer.ml));
  - how long the Archivist is waited for
    ([`archivist_waits.ml`](archivist_waits.ml)): a read's answer from its
    first send, each next part of an answer, however long the whole takes,
    and an upload's answer from its last byte. An upload the Archivist
    recorded and never answered is answered, when it is sent again under its
    key, with the resource it made;
  - an emit or an upload sent again under its `Idempotency-Key`
    ([`keys.ml`](keys.ml)). It is answered as the first was and carried out
    once. It is refused 422 with another body, and waited for while the
    first is in hand. A key is its principal's. One is refused 400 without a
    key or with one out of bounds;
  - content and uploads ([`content.ml`](content.ml)):
    - which of a resource's representations a read is given: the one it names
      by its checksum, or the one the Archivist chooses by its `Accept`,
      handed on as it came, as
      [`definitions/tables/archivist/accept_cases.ml`](../../../definitions/tables/archivist/accept_cases.ml)
      has it; and what the answer says of which it is and how long it may be
      kept;
    - a range of a resource's bytes, asked of the Archivist as it came and
      answered as it answers, by each route and by a media token; and a read
      its reader leaves part way, which the gateway leaves then;
    - the JSON-LD description, given to a read whose `Accept` names it, of a
      resource with no display too, and never to a media token; and a
      resource's annotations;
    - an anchored text added to a resource, forwarded as any file is, a
      worker's with its roles and the job it cites, and refused as the
      Archivist refuses it;
    - a path that names what is not a resource's id;
    - a read the Archivist closes its connection on without answering,
      which is sent once more, range and all, and not again, as an upload
      never is;
  - conversations ([`conversations.ml`](conversations.ml)): a message sent
    with its turn and a text a model is given, forwarded whole for the one who
    sent it, and refused as the Archivist refuses it; a conversation and a run
    as the Archivist answers them, a path that names what is no id, and one
    that is not there; and a tool call whose arguments hold a member a
    credential goes by, at any depth, refused with its value said to nobody;
  - emitting: stamping, claims, profiles, unanswerable requests, what an
    act may say it was done with, what a refusal says is wrong with a payload
    that may have several shapes, and the ids a payload and a scope may carry
    ([`emit.ml`](emit.ml));
  - who may emit each channel, as the bus registry's `mayEmit` says: 403
    without the channel's role, 400 on a channel nobody may emit, no key
    held by a 403, and, of all the channels, which a service and which a
    worker may emit ([`emitters.ml`](emitters.ml));
  - the stream: delivery, reply routing, replay and every gap reason,
    recovery, presence and the heartbeat ([`stream.ml`](stream.ml));
  - the bounds:
    - on one connection ([`bounds.ml`](bounds.ml));
    - on one principal, by role
      ([`principal_limits.ml`](principal_limits.ml));
    - on the refused requests one holder may have, and on those that name
      no holder ([`refusals.ml`](refusals.ml));
    - on one process ([`capacity.ml`](capacity.ml));
  - replicas sharing a broker ([`replicas.ml`](replicas.ml)), a broker
    outage ([`outage.ml`](outage.ml)), and what the gateway leaves on the
    broker it shares with the dispatcher ([`broker.ml`](broker.ml));
  - boot refusals, broker credentials among them, and the signing key ring
    ([`boot.ml`](boot.ml));
  - the headers on every response, as
    [`definitions/tables/gateway/response_headers.ml`](../../../definitions/tables/gateway/response_headers.ml)
    states them, and the routes that describe the gateway and the knowledge
    base ([`edge.ml`](edge.ml)).
- **Telemetry** ([`observability.ml`](observability.ml)). Each plane exports
  to a receiver of its own, which reads OTLP/HTTP as JSON or protobuf, as a
  collector does. The last case holds everything received to the rows of
  [`definitions/tables/service_telemetry/telemetry.ml`](../../../definitions/tables/service_telemetry/telemetry.ml)
  that list the gateway, in both directions:
  - every span and metric is a listed row of the listed kind, and carries
    listed attributes;
  - every row the cases' traffic can produce has arrived;
  - all of it is exported under exactly the keys the table's `resource`
    lists for the gateway, with `xynolog.kb` the DID of the knowledge base
    its document names.
- **The environment** ([`environment.ml`](environment.ml)): what each
  variable `definitions/tables/service_environment/variables.ml` lists
  changes, and the document's `logFormat`.

## Running it

The implementation and its drivers are built in their owning repository and
named in an implementation manifest. This suite does not build consumer
code. `nats-server` must be on `PATH`. From the repository's root:

```bash
dune build --root conformance/ocaml
```

```bash
./conformance/ocaml/_build/default/bin/main.exe gateway --implementations /absolute/path/to/implementations.json
```

The suite runs four workers unless `-j` says otherwise.
