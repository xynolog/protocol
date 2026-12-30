# Xynolog Protocol

**Xynolog accumulates mappings and builds the structures to navigate them.**

A mapping is a claim that some passage relates to some thing — a highlight, a comment, an entity reference, a resolved link between a mention and its target. Every one is anchored to a specific passage, attributed to the participant who asserted it, timestamped, and appended to a log that is never rewritten. Mappings only accumulate. The knowledge graph, the vector index, and the materialized views are projections built over them, so that what has accumulated can be navigated at corpus scale.

This is a *protocol* rather than an API because the participants are heterogeneous and the corpus outlives them. A person in a browser, an agent proposing references, a script ingesting sources, and a background worker doing analysis all need the same surface — and the mappings they deposit have to stay intelligible after every one of those clients has been rewritten. Anything that conforms can act as a peer; the knowledge base does not distinguish between humans and AI agents.

This page is the conceptual spine: what the protocol contains, why it is shaped this way, and what it guarantees.

## The eight verbs

Every operation belongs to one of eight verbs. They fall into three groups, by what they do to the knowledge base.

**Four verbs write.** Each adds to the record, and what it adds is permanent.

- **[Yield](flows/YIELD.md)** brings a resource in: by upload, by generation, by cloning.
- **[Mark](flows/MARK.md)** annotates a passage or a region: a highlight, a comment, an assessment, a tag, a reference.
- **[Bind](flows/BIND.md)** says what a reference refers to: the act of making a mention of "Paris" point at the right Paris.
- **[Frame](flows/FRAME.md)** defines the vocabulary the other three are expressed in: entity types and tag schemas. Neither is fixed by Xynolog; the participants in a knowledge base grow them.

Yield and Mark are where delegation enters. Each has a form done by hand and a delegated form, and the two produce the same events: `yield.resource` uploads a document while `yield.delegate` generates one, and `mark.annotation` records a highlight you made while `mark.delegate` has an agent find them across a resource. Same verb, same result, different author.

**Three verbs read.** They add no knowledge. They find and assemble what is already there, drawing on everything the knowledge base has accumulated: the record, the graph and the vector index.

- **[Browse](flows/BROWSE.md)** reads the record: resources, annotations, history and vocabulary.
- **[Match](flows/MATCH.md)** searches: for resources by text, and for what a reference could refer to, ranking the candidates.
- **[Gather](flows/GATHER.md)** assembles the context around an annotation or a resource, grounded and attributable, and lists what refers to a resource.

**One verb directs attention.**

- **[Beckon](flows/BECKON.md)** points another participant at a passage or opens a resource on their screen. It writes nothing and reads nothing. It exists because other people and agents are in the knowledge base at the same time as you.

Each verb's contract is in **[flows/](flows/README.md)**.

## Why these eight

**The set is derived from the work, not from a data model.** Put several participants in front of a shared corpus — some of them human — and a short list of questions has to have answers. How does new material get in? (Yield) How do I say something about this passage? (Mark) How do I say that this mention means that thing? (Bind) What kinds of things are we tracking? (Frame) How do I read what is here? (Browse) How do I find what's relevant? (Match) How do I assemble everything known about something? (Gather) How do I show you where to look? (Beckon) Eight questions, eight verbs. Remove any one and something becomes impossible to express rather than merely inconvenient.

**Nothing else earns verb status.** Jobs, a model's runs over a conversation, sessions, permissions, transports, and storage are how the eight get executed, secured, and delivered. They are machinery. A verb is an operation on knowledge — something a participant *does* to the corpus or to another participant's attention — and that test is what keeps the surface from growing every time the implementation does.

**The altitude is the point.** A CRUD surface is too low: every application built on it reinvents what an annotation means, and each one invents it differently. A task-shaped API ("summarize this corpus") is too high: it locks you into someone else's workflow. These eight sit at the level where operations are meaningful to the domain but say nothing about your process.

**The boundary falls where durability changes.** Applications are ephemeral — rewritten, redesigned, increasingly generated outright. The knowledge they produce is not: it accretes in an event log that outlives every one of them. So the protocol constrains exactly the operations whose consequences persist, and says nothing about presentation. You may improvise screens, layouts, and interaction idioms freely. You may not improvise what an annotation is, how a reference resolves, or what an entity type means — because those choices are permanent and shared across every application that ever touches the corpus. Without that line, each generation of each app silently invents its own micro-schema and the corpus fragments.

**The set stays closed under pressure.** The honest test of a verb vocabulary is what happens when it meets a use case it wasn't designed for. Expressive pressure arrives as *options on existing verbs* — output shape and citation controls on Yield, exclusion filters on Gather — rather than as new verbs. A chat about the corpus needed no ninth: a message is a resource that is yielded, a conversation is named with Mark and read with Browse, and an answer is grounded with Match and Gather. What chat did add is machinery. The `conversation:` channels record what a model was given, the tools it called and how it ended, as the `job:` channels carry how work is handed out.

## Separate identity, interaction, representation and application behavior

Keep four questions separate when designing a protocol feature.

| Question | Responsibility |
| --- | --- |
| Which object? | A URI identifies a knowledge base, or a resource, an annotation, a conversation, the vocabulary or a principal in one. See the [proposed `xyno:` scheme](../drafts/xyno-uri.md). |
| What interaction? | The Event Transport carries requests, replies and notifications for protocol operations. |
| Which representation? | The Content Transport transfers representations such as resource bytes or an annotation collection. |
| What should happen here? | The receiving application decides how to use the identity, including whether to initiate an interaction or retrieve content. |

For example, a citation manager can store a resource URI and a reader can display the same resource from a local copy. Neither action requires a message to another participant. To direct another participant's attention to that resource, use [Beckon](flows/BECKON.md). The resource identity stays the same in all three cases.

Keep commands out of identifiers. Define interactions and representation transfers in the relevant [transport contracts](TRANSPORT-CONTRACT.md) and leave local behavior to the application.

## What holds across every verb

**Peer symmetry.** Every operation — read, write, and coordination signal — flows through the same bus and the same event-sourced storage regardless of who initiates it. There is no privileged human path and no separate agent API. This is what makes the human/AI mix a deployment decision rather than an architectural one. The record describes a person's act and an agent's act the same way: every event carries the verified DID of its emitter, and who requested, who produced, and who is responsible are derived from that — for a human and for software alike.

**Document-grounded knowledge.** Annotations anchor to specific passages via [W3C Web Annotation](W3C-WEB-ANNOTATION.md) targets and [selectors](W3C-SELECTORS.md). The knowledge graph is a projection of those grounded relationships, never a replacement for the source material.

**The event log is the system of record.** Domain events are the durable truth; the graph, the materialized views, and the search indexes are projections that can be rebuilt from it. A projection that disagrees with the log is a bug, not a second opinion.

**Coordination is first-class.** `beckon:focus`, `beckon:sparkle`, `browse:click` and `browse:resource-open` reach every connected participant as protocol events, not as one viewer's local state. An agent can direct a person's attention to what it found, and a person can direct an agent's.

**A link names what it links to, and never acts.** `xyno:did:web:example.org:my-kb` is the knowledge base `did:web:example.org:my-kb`, `…/resources/<id>` after it one of its resources, `…/annotations/<id>` after that one of the resource's annotations, `…/conversations/<id>` after the knowledge base's one of its conversations, `…/vocabulary` its vocabulary, and `…/principals/<DID>` a person or an agent as it records them. It names a knowledge base by its permanent identity, so it means the same on every machine, and it says nothing of where a copy of one runs. **[`definitions/tables/identifiers/link_cases.ml`](../definitions/tables/identifiers/link_cases.ml)** states how every link is written and read.

## Media independence

**No document format is privileged.** A resource has an identity independent of its media type. A participant can cite a PDF or a photograph directly, without creating a Markdown note to stand for it. The knowledge base records annotations and bindings separately from the source bytes.

The eight verbs keep their meaning across media. For example, [Mark](flows/MARK.md) can highlight a sentence in Markdown, a passage on a PDF page, a region of a photograph or a few seconds of an interview. The [selector](W3C-SELECTORS.md) changes with the medium. Markdown uses text offsets and a quotation, a PDF uses page geometry, a JPEG uses image coordinates, and an MP3 uses a span of its time. In each case the record identifies the target and the participant who made the assertion.

Keep admission separate from capabilities. Every type in the [media type registry](../definitions/tables/media_types/registry.ml) can be uploaded, stored, named and retrieved. The registry declares rendering, anchoring, text extraction, authoring and generation separately. An Excel spreadsheet can be cited even when a client has no viewer and the protocol defines no way to anchor a comment to a cell.

When adding support for a medium, declare its capabilities in the registry and extend the relevant contracts and conformance cases. A new way to select a passage belongs in the anchoring model. It leaves the resource identifier and the meaning of Mark unchanged.

## One authority, generated clients

The bus is not defined in prose. The bus registry is its machine-readable authority, written in **[`definitions/tables/bus/registry.ml`](../definitions/tables/bus/registry.ml)**: every channel, the schema of what it carries, the request and reply channels of every operation, which channels are events of the record, who receives each, and the payload field a relayed frame's trace rides in. [CHANNELS.md](CHANNELS.md) is the readable inventory.

The SDKs *generate* their channel tables from the registry. Implementations in many languages derive from one definition, which is the practical answer to "is this a protocol or just a TypeScript library."

The same holds one level up. **[`definitions/tables/client/surface.ml`](../definitions/tables/client/surface.ml)** declares every method an SDK gives each verb and the shape of what it returns, and the members of what a worker is handed: its claims, and a job it holds. Every SDK is held to it: a lint checks each SDK's methods and those members against the table, and each SDK's own tests run the table's cases.

## Speaking the protocol

The eight verbs are also the eight namespaces of a client in every SDK: `yield`, `mark`, `bind`, `frame`, `browse`, `match`, `gather` and `beckon`. The protocol's vocabulary and the typed surface are one to one, so there is no translation step between reading a verb's contract and writing code. Beside the eight, a client has namespaces for the machinery: `job` and `conversation`, for work handed out and for a model's runs, and `auth` and `system`, for the gateway's own answers. In Python, whose names are the surface's own (`sign_in_device` and `session_from_kept` are `signInDevice` and `sessionFromKept` in Python's spelling):

```python
from xynolog.channels import BRIDGED_CHANNELS
from xynolog.http import DeviceCode, session_from_kept, sign_in_device
from xynolog.session import MemorySignIn
from xynolog.timing import ClientTiming, TransportTiming
from xynolog.types import BindBodyOperation, HttpEndpoint, KbTarget, LinkingJobParams, SpecificResource

kb = KbTarget(id="demo", label="Demo", endpoint=HttpEndpoint(kind="http", host="localhost", port=4000, protocol="http"))
kept = MemorySignIn()


def show(code: DeviceCode) -> None:
    print(f"Approve at {code.verification_uri_complete or code.verification_uri}")


await sign_in_device(kb, kept, show, timing=TransportTiming())
async with session_from_kept(
    kb, kept=kept, channels=BRIDGED_CHANNELS, client_timing=ClientTiming(), transport_timing=TransportTiming()
) as session:
    xynolog = session.client
    await xynolog.mark.delegate(resource_id, LinkingJobParams(motivation="linking", entity_types=["Person"]))  # write
    context = (await xynolog.gather.annotation(resource_id, annotation_id)).response  # read
    results = await xynolog.match.search(resource_id, annotation_id, context)  # read
    await xynolog.bind.body(  # write
        resource_id,
        annotation_id,
        [BindBodyOperation(op="add", item=SpecificResource(type="SpecificResource", source=target_resource_id, purpose="linking"))],
    )
```

Three surfaces speak these verbs:

- **The SDKs**, in [TypeScript](https://github.com/xynolog/sdk/tree/main/typescript/sdk/README.md), [Rust](https://github.com/xynolog/sdk/tree/main/rust/sdk/README.md), [Python](https://github.com/xynolog/sdk/tree/main/python/sdk/README.md), [Go](https://github.com/xynolog/sdk/tree/main/go/README.md), [Kotlin](https://github.com/xynolog/sdk/tree/main/kotlin/sdk/README.md) (for Java programs too), [Swift](https://github.com/xynolog/sdk/tree/main/swift/sdk/README.md), [C#](https://github.com/xynolog/sdk/tree/main/csharp/sdk/README.md), [Haskell](https://github.com/xynolog/sdk/tree/main/haskell/sdk/README.md) and [OCaml](https://github.com/xynolog/sdk/tree/main/ocaml/sdk/README.md), are the typed clients everything else is built on. See **[the builder docs](https://github.com/xynolog/docs/blob/main/builder/README.md)**.
- **[Agent skills](https://github.com/xynolog/docs/tree/main/builder/skills)** are ready-made skill definitions that agentic coding assistants use to work in a knowledge base without writing integration code.
- **[The launcher](https://github.com/xynolog/cli/tree/main/README.md)**, the `xynolog` binary, exposes the verbs as terminal commands against a running stack; `xynolog <verb> --help` for each.

For product framing, and where to start as a builder, an implementer or a contributor, see the **[docs README](https://github.com/xynolog/docs/blob/main/README.md)**.

## The specifications

| Doc | What it specifies |
|---|---|
| [flows/](flows/README.md) | Each of the eight verbs: its operations, what it records, and the rules a client can rely on |
| [EVENT-BUS.md](EVENT-BUS.md) | The bus: channel naming, identity stamped by the gateway, correlation, scoping, what is recorded |
| [CHANNELS.md](CHANNELS.md) | The channel inventory, by class |
| [ARCHIVIST.md](ARCHIVIST.md) | The record: the event log, the views and the other files the Archivist keeps, the commands it records, the reads and the HTTP surface it answers, the facts it publishes |
| [JOBS.md](JOBS.md) | Delegated work: who asks for a job and who holds it, the job record and its states, the `job:*` channels the dispatcher answers, claims and their order, checkpoints, retries, cancellation |
| [STEWARD.md](STEWARD.md) | The Steward, the part of the dispatcher's program that asks for what is lacking: its rules and the words they are made of, when it looks at a resource, what it asks for and when it asks again |
| [WORKER-CONTRACT.md](WORKER-CONTRACT.md) | What every worker promises, in any language: when it claims, the lifecycle it reports, cancellation, liveness |
| [WORKER-SERVICE.md](WORKER-SERVICE.md) | The Worker service, the process a worker image runs: its configuration document and what it refuses to start on, its agents, what it reads for a job, what it asks its model and does with the answer, what it commits and reports, how it stops |
| [WEAVER.md](WEAVER.md) | The Weaver, the process a weaver image runs: the events it follows and what each does to the graph, what the graph holds, how far it says it has applied, and how it repairs the graph when it starts and when it is asked |
| [SMELTER.md](SMELTER.md) | The Smelter, the process a smelter image runs: the events it follows and what each does to the vector index, what it decides for each resource and says, which anchored text it indexes, and how it repairs the vector index when it starts |
| [LIBRARIAN.md](LIBRARIAN.md) | The Librarian, the process a librarian image runs: its configuration document and what it refuses to start on, the eight requests it answers from the graph, the vector index and its models, how each candidate of a reference is scored, the context it gathers around an annotation and around a resource, and what it waits for of the Weaver and the Smelter |
| [TRANSPORT-CONTRACT.md](TRANSPORT-CONTRACT.md) | What every transport promises a client, in any language |
| [TRANSPORT-HTTP.md](TRANSPORT-HTTP.md) | The HTTP transport: `/bus/emit`, the `/bus/subscribe` stream, content, limits |
| [LAUNCHER-CONTROL.md](LAUNCHER-CONTROL.md) | `xynolog control`, the launcher's API for a program that drives it: framing, versions, params, errors, progress, turns, cancellation, shutdown, secrets, and how each command's options map to it |
| [CACHE-SEMANTICS.md](CACHE-SEMANTICS.md) | The numbered behaviors every SDK's live queries are held to |
| [RBAC.md](RBAC.md) | Roles: the one authorization decision, and the two roles, a service's and a worker's |
| [W3C-WEB-ANNOTATION.md](W3C-WEB-ANNOTATION.md), [W3C-SELECTORS.md](W3C-SELECTORS.md) | The annotation model, and which selectors apply to which media |

The machine-readable half is [`definitions/`](../definitions/): OCaml values that hold the OpenAPI documents' paths and schemas, the bus registry, the SDK surface, and the shared case tables every implementation runs. `make generate` prints them as JSON under `specs/` and `conformance/`.
