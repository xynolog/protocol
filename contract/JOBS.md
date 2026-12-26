# Job Protocol

This document specifies the job protocol as the dispatcher implements it: the job record and its
states, the ten `job:*` channels the dispatcher answers, the four it emits on its own, the jobs it asks
for itself, the jobs it keeps back, its periodic work, and how it reports health. It describes current behaviour. Behaviour that is a known defect is
not stated as a rule anywhere below; it is listed under [Known defects](#known-defects), and a rule
section that touches one says what happens and links there.

The client side of the two job types is in the flow documents: [Yield](flows/YIELD.md), whose
`yield` job makes a resource, and [Mark](flows/MARK.md), whose `mark` job annotates one. What a
worker promises is [WORKER-CONTRACT.md](WORKER-CONTRACT.md), and how one is built is in the
[`xynolog-worker` skill](https://github.com/xynolog/docs/blob/main/builder/skills/xynolog-worker/SKILL.md). Channel payloads
are named in [the registry](../definitions/tables/bus/registry.ml); the bus conventions this document
relies on (`_userId`, `correlationId`, audiences) are in [EVENT-BUS.md](EVENT-BUS.md). The
[dispatcher conformance suite](../conformance/ocaml/dispatcher/README.md) checks a running
dispatcher against this document.

## The dispatcher

**The dispatcher is the knowledge base's job control plane.** It holds the queue, admits new jobs,
hands each one to a worker that claims it, and records how it ended. It asks for a job itself where
something should exist and does not ([What the dispatcher asks for itself](#what-the-dispatcher-asks-for-itself)),
and keeps a job back until its resource has what the job needs ([What a job needs](#what-a-job-needs)).
Ids, job types, parameters and status flow through it, and it reads what the record says of a resource.
Content never flows through it: a worker reads a resource's bytes on the gateway and
writes its annotations back through the bus, and the dispatcher sees neither.

It is not:

- **a worker.** It runs nothing. A job is performed by a process holding the worker role, which
  claims it.
- **the system of record.** The event log is. The dispatcher's queue is operational state. The
  lifecycle facts that are recorded — `job:started`, `job:assigned`, `job:completed`, `job:failed`,
  `job:cancelled` — are written by the Stower from `job:start`, `job:assign`, `job:complete`,
  `job:fail` and `job:conclude`. The dispatcher emits none of the five past-tense events.
- **reachable directly.** Its only bus connection is a client of the gateway: an SSE subscription to
  its ten channels, to the events that have it [look at a resource](#when-the-dispatcher-looks) and to the
  replies to the reads it makes, and `POST /bus/emit` for what it sends. It signs in as its service account, an agent, so everything it emits carries
  that account's DID as `_userId`. Apart from `/health` it has no HTTP surface. It connects to the
  messaging broker for its queue storage only; workers never touch that storage.

**There is exactly one dispatcher per knowledge base.** It receives every frame on its channels as a
subscriber, not as one member of a competing group, so a second dispatcher would also admit every
`job:create` and answer every `job:claim`. What it asks for itself it would not ask for twice, since
[the id says what is asked for](#the-id-of-a-job-a-rule-asks-for). Nothing in the dispatcher enforces this; see
[Known defects](#known-defects).

## Configuration

**The dispatcher reads one document, named by its `--config` flag,** and defaults nothing. The
document is a [`DispatcherConfig`](../definitions/schemas/dispatcher/dispatcher_config.ml): the knowledge base it serves ([`KbIdentity`](../definitions/schemas/components/schemas/kb_identity.ml): its name and domain, which its telemetry names it by), the
gateway's URL, the issuer its service account signs in at, the broker holding the queue, the port it
answers `/health` on, the queue's clocks, and its log level and format. Its image passes
`--config /etc/xynolog/dispatcher.json`, and the launcher writes the document there, from the
knowledge base's stack documents. Started without `--config`, or with a path that names no file, no JSON, or a
document the schema refuses, the dispatcher writes the refusal [`definitions/tables/service_environment/boot_refusals.ml`](../definitions/tables/service_environment/boot_refusals.ml) states to stderr and exits
with status 1 before it serves.

The document carries no secret. A broker credential is named, as the environment variable that holds
it (`queue.userEnv`, `queue.passwordEnv`), and a named variable that is unset is refused at boot, the
refusal naming the member by its JSON pointer (`/queue/passwordEnv`). The
dispatcher's other inputs are the environment variables
[definitions/tables/service_environment/variables.ml](../definitions/tables/service_environment/variables.ml) lists
for it: its service account, `XYNOLOG_OIDC_CLIENT_ID` and `XYNOLOG_OIDC_CLIENT_SECRET`, the bus log, and
the telemetry variables.

**The dispatcher signs in once, and gives up when the gateway does not answer.** It exits with
status 1, having said which address did not answer. Starting it again is left to whatever
supervises it.

**Who may emit a job channel is the bus registry's `mayEmit`.** Any authenticated principal may
send the five requests. Only a principal whose token carries `xynolog-worker` may emit the five
one-way channels, and the gateway refuses anyone else 403. The dispatcher admits a `job:claim` only
from a worker, and acts on the job a one-way frame names. See [RBAC.md](RBAC.md).

## The job record

A job is one record, keyed by its id.

| Field | Present | Value |
|---|---|---|
| `status` | always | `pending`, `running`, `complete`, `failed` or `cancelled` |
| `metadata.id` | always | `job-` followed by 32 lowercase hexadecimal digits: a random UUID's, made at admission, or, on a job a rule asked for, [derived from what is asked for](#the-id-of-a-job-a-rule-asks-for) |
| `metadata.type` | always | the [`JobType`](../definitions/schemas/components/schemas/job_type.ml): `mark` or `yield` |
| `metadata.userId` | always | the requester, whom the job is for: the `_userId` the gateway stamped on the `job:create`, or, on a job a rule asked for, [whoever the record says is behind the resource](#what-the-dispatcher-asks-for-itself) |
| `metadata.rule` | on a job a rule asked for | the rule's name ([`JobRule`](../definitions/schemas/components/schemas/job_rule.ml)). A job without one was asked for by its requester |
| `metadata.created` | always | ISO-8601 time of admission |
| `metadata.revision` | always | how many times the record has been written: `1` at admission, and one more at every write after it |
| `metadata.retryCount` | always | attempts re-queued so far; `0` at admission |
| `metadata.maxRetries` | always | the retry budget of its kind of job: [`definitions/tables/jobs/budgets.ml`](../definitions/tables/jobs/budgets.ml) |
| `metadata.completedUnits` | after a checkpoint | units finished by any attempt ([Checkpoints](#checkpoints)) |
| `metadata.unitCursors` | after a checkpoint that states a cursor | the furthest each unit begun got, and what it had counted there ([Checkpoints](#checkpoints)) |
| `params` | always | the job's params as the dispatcher holds them ([Admission](#jobcreate)) |
| `startedAt` | `running`, `complete`; `failed` and `cancelled` when the job was running | ISO-8601 time of the claim |
| `progress` | `running` | the last recorded progress report; `{}` at the claim |
| `completedAt` | `complete`, `failed`, `cancelled` | ISO-8601 time of the terminal transition |
| `result` | `complete` | the `result` of the `job:complete`, or `{}` |
| `error` | `failed` | the `error` of the `job:fail` that ended it, or the dispatcher's own |
| `failureClass` | `failed`, when the failure has a class | the `failureClass` of the `job:fail` that ended it; `transient` from the [dead-worker sweep](#periodic-work); `deterministic` where [what the job needs will not come](#what-a-job-needs) |
| `cancelRequestedBy` | `running`, once a cancellation of it is accepted | who asked: the `_userId` of the first `job:cancel-requested` naming it ([`job:cancel-requested`](#jobcancel-requested)) |
| `cancelledBy` | `cancelled`, when the queue has a record of it | who asked for the cancellation: the `_userId` of the `job:cancel-requested` that cancelled it, or the `cancelRequestedBy` of its running record ([`job:cancel`](#jobcancel)) |

Beside the record the store keeps a **liveness time**, set to now by every write to the record:
admission, the claim, each recorded progress report, each checkpoint and every transition. The
write of `cancelRequestedBy` is the one that does not set it: a request to stop is no sign that the
worker lives. The [dead-worker sweep](#periodic-work) reads it.

**Of two copies of a job, the one with the higher `metadata.revision` is the later,** whichever came
last. Every write of the record adds one to it, a checkpoint's and that of `cancelRequestedBy` among
them. A client is given copies of a job by a claim, a status, a list and an announcement, and they
come in no fixed order: the dispatcher handles frames concurrently ([Channels](#channels)), and
across channels there is no order ([TRANSPORT-CONTRACT.md](TRANSPORT-CONTRACT.md#order)). It is the
record's own count, and not the revision the broker gives the key ([Storage](#storage)).

There are exactly five states. There is no `claimed`, `retrying` or `declined` state: a claim is
`pending → running`, and a retry is `running → pending` with `retryCount` one higher. Nor is there one for
a job that is [kept back](#what-a-job-needs): it is `pending`, and nothing in its record says that it is
kept back, or why.

### The state machine

| From | To | Trigger | Recorded | Emitted, beside `job:announce` |
|---|---|---|---|---|
| — | `pending` | `job:create`, admitted; or [a rule](#what-the-dispatcher-asks-for-itself) | a new record, with `rule` where a rule asked | `job:created`, the reply to a `job:create`; `job:queued` when a worker may have the job ([below](#jobqueued)) |
| `pending` | `running` | `job:claim` | `startedAt`, `progress: {}` | `job:claimed` (reply), then `job:assign` |
| `running` | `running` | `job:report-progress`, when it is recorded ([below](#jobreport-progress)) | `progress` replaced whole | nothing |
| `running` | `running` | `job:checkpoint` | `completedUnits` and `unitCursors` merged | nothing, and it is not announced |
| `running` | `running` | `job:cancel-requested` naming it | `cancelRequestedBy`, unless the record holds one | `job:cancel-ok` (reply) |
| `running` | `complete` | `job:complete` | `completedAt`, `result`; `progress` dropped | nothing |
| `running` | `pending` | `job:fail` when a retry is allowed | `retryCount + 1`, checkpoint merged; `startedAt`, `progress`, `cancelRequestedBy` and the error dropped | `job:queued` when the job is redelivered |
| `running` | `failed` | `job:fail` when no retry is allowed | `completedAt`, `error`, the failure's class when it has one, checkpoint merged | nothing |
| `pending` | `failed` | [what the job needs will not come](#what-a-job-needs) | `completedAt`, `error`, `failureClass` `deterministic`; no `startedAt` | `job:conclude` |
| `running` | `pending` or `failed` | the dead-worker sweep | as `job:fail`, with the sweep's error, the class `transient` and no units | `job:conclude`; then `job:queued` on a retry |
| `pending` | `cancelled` | `job:cancel-requested` naming it; or `job:cancel` | `completedAt`; `cancelledBy`, on a `job:cancel-requested`; no `startedAt` | `job:cancel-ok` (reply to `job:cancel-requested`), and `job:conclude` |
| `running` | `cancelled` | `job:cancel` | `completedAt`; `cancelRequestedBy`, if the record holds one, becomes `cancelledBy`; `startedAt` kept | `job:conclude` |
| `complete`, `failed`, `cancelled` | removed | retention ([below](#periodic-work)) | the record is deleted | nothing |
| unknown: the record does not decode | removed | retention | the record is deleted | nothing |

**Terminal states are absorbing.** No trigger moves a job out of `complete`, `failed` or
`cancelled`; retention only deletes it.

**A command that names a job not in the state it needs has no effect.** `job:complete`,
`job:fail`, `job:report-progress` and `job:checkpoint` act only on a `running` job; `job:cancel` only
on a `pending` or `running` one. For anything else, including an id with no record, nothing is
written, nothing is emitted, and no reply is sent; at most the dispatcher logs it.

**A change is announced when it is written.** The dispatcher tells every client how the job stands,
with [`job:announce`](#jobannounce), whoever or whatever made the change. A checkpoint is the one it
does not announce. No worker's frame states a cancellation, the sweep's conclusion of a job, or the end of
one no worker had, so the dispatcher says each of those with [`job:conclude`](#jobconclude) as well, which
the Stower records.

## Channels

The dispatcher answers ten channels. Five are registry **operations** (one request, one correlated
reply on the result or the failure channel); five are one-way and never replied to.

| Channel | Registry kind | Audience | Reply |
|---|---|---|---|
| `job:create` | operation | — | `job:created` / `job:create-failed` |
| `job:claim` | operation | — | `job:claimed` / `job:claim-failed` |
| `job:cancel-requested` | operation | — | `job:cancel-ok` / `job:cancel-failed` |
| `job:status-requested` | operation | — | `job:status-result` / `job:status-failed` |
| `job:list-requested` | operation | — | `job:list-result` / `job:list-failed` |
| `job:complete` | event | everyone | none |
| `job:fail` | event | everyone | none |
| `job:report-progress` | event | everyone | none |
| `job:checkpoint` | command | declared | none |
| `job:cancel` | command | declared | none |

What holds for all ten:

- **The gateway checks the payload first.** A payload that does not match the channel's schema is
  refused to its emitter with `400` and never reaches the dispatcher. The gateway replaces any
  `_userId` and `_roles` the emitter wrote with the verified principal's DID and roles.
- **A frame that does not decode changes no job.** One that did not pass a gateway may not be its
  channel's payload: a field missing or of another type, or an id its kind refuses
  ([`ResourceId`](../definitions/schemas/components/schemas/resource_id.ml),
  [`JobId`](../definitions/schemas/components/schemas/job_id.ml),
  [`UserId`](../definitions/schemas/components/schemas/user_id.ml),
  [`AnnotationId`](../definitions/schemas/components/schemas/annotation_id.ml)), an empty one included.
  The dispatcher decodes a frame before it reads any of it, so such a frame is never acted on in
  part. For the five operations the reply is the failure channel, with no code and the message
  `a <channel> that is not a <payload schema>: <what did not decode>`, before the queue is
  consulted. A one-way command is dropped: nothing is answered, and the dispatcher logs
  `A command that does not decode` with the channel and the reason. An id that is absent is not this
  case: the sections below say what each channel does without one. Nor is a member the schema does not
  name, which is read past: workers of earlier releases send `durability` with `job:complete` and
  `job:fail`.
- **All ten are emitted globally,** never resource-scoped. `job:complete`, `job:fail` and
  `job:report-progress` reach every client (`audience: everyone`): the dispatcher applies them to the
  queue by `jobId`, a caller that created the job filters by `jobId`, and a resource's viewers filter
  by `resourceId`. A resource-scoped emit of any of the ten reaches only clients joined to that
  resource's scope for that channel, which the dispatcher never is, so the queue does not see it.
- **An operation request that no dispatcher hears is answered by the gateway,** on the operation's
  failure channel with `code: "peer-unavailable"` and the message
  `No subscriber for <channel>: the service that answers it is not connected`.
  A one-way frame that no dispatcher hears is lost: a `job:complete` or `job:fail` the dispatcher
  never receives leaves the job `running` until the [dead-worker sweep](#periodic-work).
- **A failure reply is a `CommandError`**: `message`, and `code` only where the sections below give
  one. The dispatcher's own refusals that a caller acts on carry one: a claim's, and that of the status
  of a job the queue does not have. `job:create`'s carries one when a read it made failed with it.
- **Frames are not serialized.** Two frames for the same job may be handled concurrently. Each
  transition is atomic in the store ([Storage](#storage)), so one of two racing transitions wins and
  the other finds the job no longer in the state it needs.

### `job:create`

Admits a new job. Reads the job description and `_userId`
([`JobCreateCommand`](../definitions/schemas/components/schemas/job_create_command.ml)).

**A job description is its `jobType` and its params.** `jobType` is the verb that asks for the job:
`mark` annotates a resource, `yield` makes one, or makes the anchored text of one. What a `yield` job
makes is in its params, as `yields`.

| `jobType` | Its resource | `params` |
|---|---|---|
| `mark` | the command's `resourceId` | [`MarkJobParams`](../definitions/schemas/components/schemas/mark_job_params.ml): one of five schemas, told apart by `motivation` (`highlighting`, `commenting`, `assessing`, `linking`, `tagging`). Each motivation takes its own params and no others; [Mark](flows/MARK.md#delegation) lists them |
| `yield`, whose `yields` is `resource` | none of its own: the one its context focuses on | [`GenerationJobParams`](../definitions/schemas/components/schemas/generation_job_params.ml): what to make, and the gathered `context` to make it from. `title`, `storageUri` and `context` are required |
| `yield`, whose `yields` is `anchored-text` | the command's `resourceId`: the one whose text it is | [`AnchoredTextJobParams`](../definitions/schemas/components/schemas/anchored_text_job_params.ml): `mediaType` and `contentChecksum`, the type of the resource's display, without its parameters and in lower case, and its checksum, which are required, and `replaces`, the checksum of the anchored text this one is to take the place of |

**A job for a text names the file it is for:** its type, so that it goes to a worker that reads that type,
and the checksum of its bytes, since a text belongs to the bytes it was read from. Whoever asks for the job
read both from the resource's description. Where the display has other bytes by the time a worker begins, the
job adds nothing, and where it is given other bytes after that, the job goes on and adds the text of those
it read ([WORKER-SERVICE.md](./WORKER-SERVICE.md#giving-a-resource-its-text)). Admission
compares neither with anything: it reads no resource.

**The gateway refuses what is not a job description,** with `400`, in the schema check every channel
gets. So the dispatcher is never sent:

- a `jobType` that is neither of the two;
- a `mark` job with no `resourceId`, with no `motivation` or one no job has, or with a param its
  motivation does not take;
- a linking job whose `entityTypes` is absent or empty, or a tagging job whose `schemaId` or
  `categories` is;
- a `yield` job that does not say what it `yields`, or says what no job yields;
- a job for a resource that names a `resourceId` beside its params, one whose `title` or `storageUri`
  is absent or empty, or one whose `context` is absent or has no focus the focus rule reads;
- a job for an anchored text with no `resourceId`, with no `mediaType` or one whose text is not
  derived, with no `contentChecksum`, or with a param it does not take;
- a job that states a `rule`: only the dispatcher says that a rule asked.

A param that a job for a resource does not take passes the gateway, because the schema of those params
is open. The dispatcher refuses it (check 4).

**Admission.** The checks run in this order; the first that fails is the reply,
`job:create-failed` with the refusal below, whose message
[`definitions/tables/dispatcher/messages.ml`](../definitions/tables/dispatcher/messages.ml) states word for word, as it
states every refusal the dispatcher makes itself. Only a refusal because a read failed carries a `code`
([The two reads](#jobcreate)).

| # | Applies to | Check | Refusal |
|---|---|---|---|
| 1 | all | `_userId` is present | `create-without-user` |
| 2 | `mark`, linking | every member of `params.entityTypes` is a registered entity type (**read 1**) | `entity-type-not-registered`, naming the unregistered members |
| 3 | `mark`, tagging | `params.schemaId` names a registered tag schema (**read 2**) | `tag-schema-not-registered` |
| 4 | `yield`, a resource | every param is one `GenerationJobParams` names | `yield-parameter`, naming the params it does not take |
| 5 | `yield`, a resource | when `params.entityTypes` is present and not empty: every member is a registered entity type (**read 1**) | `entity-type-not-registered` |
| 6 | all | the store accepts the new record | the store's error message |

**The focus rule** derives the resource of a job that yields one from its gathered context,
`params.context.focus`: when `focus.kind` is `"resource"`, the resource is `focus.resource["@id"]`;
when it is `"annotation"`, it is `focus.sourceResource["@id"]`, the resource the focal annotation is
on. A focus of any other kind, or an `@id` that is not a
[`ResourceId`](../definitions/schemas/components/schemas/resource_id.ml), is not a
`JobCreateCommand`. For any other job the resource is the command's `resourceId`.

**The two reads** ask the Archivist over the bus, as the dispatcher's own requests:
`browse:entity-types-requested` (read 1) and `browse:tag-schemas-requested` (read 2), each with an
empty payload. They are made per `job:create`, only where the table says, after check 1, never
cached. No job needs both. Each waits up to 30 seconds. When a read fails, `job:create` is refused with the read's own message, and with
its `code` when the read's failure carried one. For an Archivist that is not connected, the read's
failure is the gateway's `peer-unavailable`
([`definitions/tables/gateway/messages.ml`](../definitions/tables/gateway/messages.ml)'s `failures`), and the refusal arrives
at once. A job that triggers
neither read is admitted without the Archivist.

**A job is admitted whether or not its resource has what it needs.** One that has to wait for it is
[kept back](#what-a-job-needs), and whoever asked asks once.

**The record.** On admission the dispatcher builds the record — a new id, `revision: 1`,
`retryCount: 0`, `maxRetries` by the kind of job, `created` now, `userId` the requester —
and holds the job's params as they came, with what it adds
([`JobParams`](../definitions/schemas/components/schemas/job_params.ml)):

- `resourceId`, the resource derived above;
- for a tagging job `schema`, the tag schema its `schemaId` names, so the worker needs no registry of
  its own;
- for a `yield` job whose context focuses on an annotation `annotationId`, that annotation's id
  (`focus.annotation.id`), so that whoever is given the job without its `context` still knows which
  annotation it was asked for.

Nothing the caller sent is changed or removed: `schemaId` stays beside `schema`.

**Reply.** `job:created` with `{ response: { jobId } }`. The job is stored as `pending` before the
reply is sent. `job:announce` for the new job is emitted when it is stored and `job:queued` when the
store delivers it, each independently of the reply, so the order of the three is not fixed.

### `job:claim`

Hands the caller the next pending job its claim matches. Reads `accepts`, `_roles` and
`_userId` ([`JobClaimCommand`](../definitions/schemas/components/schemas/job_claim_command.ml)).

1. **The caller must be a worker.** `_roles` must contain `xynolog-worker`, the role the gateway
   stamps from the caller's token. Otherwise the reply is `job:claim-failed`, the refusal
   `not-a-worker`, with `code: "unauthorized"`. This is checked before
   the queue is consulted, so a refused caller learns nothing about pending work.
2. **The claim names the jobs it takes, and is atomic.** `accepts` is a list of
   [`JobFilter`](../definitions/schemas/components/schemas/job_filter.ml), at least one. A filter is a
   partial job description: `{ jobType: "mark", params: { motivation } }` for the `mark` jobs of one
   motivation, `{ jobType: "yield", params: { yields: "resource" } }` for the jobs that yield a
   resource, or `{ jobType: "yield", params: { yields: "anchored-text", mediaType } }` for the jobs
   that yield the text of a file of one type. A job matches a filter when every field the filter states
   equals the job's at the same path; what the filter leaves out is not compared. The job is compared
   as [`job:queued`](#jobqueued) gives it, and
   [`definitions/tables/jobs/filter_cases.ml`](../definitions/tables/jobs/filter_cases.ml) is the table
   every implementation answers alike. The gateway refuses a claim with no filter, a `mark` filter with
   no motivation, a `yield` filter that does not say what is yielded, one for texts that names no type,
   and a filter that states any other field. The dispatcher moves one pending job that matches any of
   the filters to `running`: the first of them [in order](#in-what-order), passing over each that is
   [kept back](#what-a-job-needs). Of any number of simultaneous claims, exactly one wins each pending job.
3. **Nothing to claim is a decline, not an error:** `job:claim-failed`, the refusal
   `none-pending`, with `code: "none-pending"`.
4. **After the transition,** one check runs before the reply: `_userId` is present, else the
   refusal `claim-without-user`, with no code, and the job is left `running`
   ([Known defects](#known-defects)).
5. **Reply:** `job:claimed` with `{ response: <the running record> }`, then [`job:assign`](#jobassign).

`job:claimed`'s `response` is the whole record as it stands after the claim:

| Field | Value |
|---|---|
| `status` | `"running"` |
| `metadata` | `id`, `type`, `userId` (the requester), `rule` on a job a rule asked for, `created`, `revision`, `retryCount`, `maxRetries`, and `completedUnits` / `unitCursors` when a previous attempt checkpointed |
| `params` | as stored at admission |
| `startedAt` | the time of this claim |
| `progress` | `{}` |

A worker reads the job's identity, parameters, retry budget and checkpoint from it. A retried job's
claim carries the checkpoint its earlier attempts left, which is how a retry resumes.

#### In what order

**What people asked for comes first, as they asked for it. Then what rules asked for, the newest first.**
Of the pending jobs a claim matches, it takes:

1. of those that have no `rule`, the one with the oldest `metadata.created`, and by id among equals;
2. where there is none, of those that have one, the one with the newest `metadata.created`, and by id
   among equals.

A job that was put back to `pending` keeps its `created`, and so its place. The order is by the records
alone, and not by what the broker delivered when, so a restart changes nothing of it.

**A text that somebody's job waits for has that job's place.** Where a rule asked for a text, and a pending
job with no `rule` is [kept back](#what-a-job-needs) for it, the job for the text stands among those of the
first kind, where the job that waits stands: the first of them, if there are more. When none waits for it any
longer, it stands where it stood.

**A job that waits changes when a text is made, and never whom it is for.** The job for the text keeps its
requester, who is [whoever is behind the resource](#what-the-dispatcher-asks-for-itself), and its `rule`. Its
turn alone goes by the job that waits, and nothing records that it did. Whoever asks for the text itself has a
job of their own for it, in their name.
*Held by `dispatcher/order`.*

### `job:complete`

Concludes a running job. Reads `jobId`, `jobType` and `result`
([`JobCompleteCommand`](../definitions/schemas/components/schemas/job_complete_command.ml)).

**A completion is its verb's.** `JobCompleteCommand` is one of two, told apart by `jobType`, and
each carries the result its verb reports:

| `jobType` | `result` |
|---|---|
| `mark` | [`MarkJobResult`](../definitions/schemas/components/schemas/mark_job_result.ml): the job's counts (`found`, `persisted`, and `errors` when some of what was proposed could not be anchored in the text), or a decline |
| `yield` | [`YieldJobResult`](../definitions/schemas/components/schemas/yield_job_result.ml): the resource the job made ([`YieldJobDone`](../definitions/schemas/components/schemas/yield_job_done.ml)), what became of the text it was to add ([`AnchoredTextJobDone`](../definitions/schemas/components/schemas/anchored_text_job_done.ml)), or a decline |

The gateway refuses, with `400`, a completion whose result is the other verb's: it is not the
schema. A completion that is well formed for one verb and names a running job of the other has no
effect: the dispatcher logs `job:complete of another verb than the job's`, and the job stays
`running`. The Archivist records no `job:completed` for it, and logs the same words, when the
resource's stream holds the job's `job:assigned` or `job:started`
([ARCHIVIST.md](ARCHIVIST.md#vocabulary-profiles-and-jobs)).

**And it is of what the job yields.** The resource a job made completes one that yields a resource, and
what became of a text completes one that yields an anchored text. A decline, or no `result`, completes
either. A completion of a running `yield` job that tells of the other has no effect either: the
dispatcher logs `job:complete of another thing than the job yields`, the job stays `running`, and the
Archivist does as above, in the same words.

A `yield` completion may name `annotationId`, the annotation its context was focused on; a `mark`
completion names none.

**What is stored is any verb's.** The job moves to `complete`, and its record holds the result as a
[`JobResult`](../definitions/schemas/components/schemas/job_result.ml): one of the four, with no field
that says which. The record's `metadata.type` and `params` say which job it answers, and the four share
no member. `result` absent is stored as `{}`. `resourceId`, `attempt`, `annotationId`, `instrument`
and `_userId` are not read. No reply: the end is announced
([`job:announce`](#jobannounce)).

### `job:fail`

Concludes an attempt that failed. Reads `jobId`, `error`, `completedUnits`, `unitCursors` and
`failureClass` ([`JobFailCommand`](../definitions/schemas/components/schemas/job_fail_command.ml)). The
checkpoint in the payload is merged into the record ([Checkpoints](#checkpoints)), then the job is
retried or failed ([Retries](#retries)). The payload's `willRetry` is not read; the dispatcher
decides for itself, with the predicate the worker used to compute it. `attempt`, `resourceId`,
`jobType`, `annotationId`, `instrument` and `_userId` are not read. No reply: that the job
is `pending` again, or has failed, is announced ([`job:announce`](#jobannounce)).

### `job:report-progress`

Records progress on a running job. Reads `jobId`, `progress` and `percentage`
([`JobReportProgressCommand`](../definitions/schemas/components/schemas/job_report_progress_command.ml));
the record's `progress` is replaced by the payload's `progress`, or by `{ percentage }` when
`progress` is absent. No reply: a report is announced when it is recorded
([`job:announce`](#jobannounce)).

**A report that comes too soon waits, and the latest one is kept.** One arriving within the
document's `progressWriteIntervalMs` of the last one recorded for that job takes the place of any that
waits already, and is recorded when the interval has passed. So progress is written no more often
than that, and the record still comes to hold the last the worker reported. Until a report is
recorded it is no write: it does not refresh the job's liveness. One still waiting when the job stops
running is dropped, so that no attempt's report is recorded on the next. A dispatcher that stops
loses the ones it holds.
*Held by `dispatcher/clocks`.*

### `job:checkpoint`

Records a running job's finished units as they finish, so a worker that dies without a `job:fail`
still leaves them. Reads `jobId`, `completedUnits` and `unitCursors`
([`JobCheckpointCommand`](../definitions/schemas/components/schemas/job_checkpoint_command.ml)) and merges
them into the record ([Checkpoints](#checkpoints)). Never throttled. No reply, and it is not
announced: nothing limits how often a worker sends one.

### `job:cancel-requested`

Asks for one job to be cancelled, named by its id. Reads `jobId`
([`JobCancelRequest`](../definitions/schemas/components/schemas/job_cancel_request.ml)) and `_userId`,
the stamp the gateway writes on every payload it takes ([EVENT-BUS.md](EVENT-BUS.md)). A
cancellation selects no other way: a request that names no job is not a `JobCancelRequest`, and the
gateway refuses it at its door. A request with no `_userId` is refused before the queue is consulted:
`job:cancel-failed`, the refusal `cancel-without-user`, no code: a request to cancel names who asks.

| The job named | Effect | `cancelled` |
|---|---|---|
| no such job | none | `false` |
| `pending` | cancelled now, `cancelledBy` the request's `_userId`, and concluded ([`job:conclude`](#jobconclude)) | `true`, or `false` if it left `pending` first |
| `running` | its record keeps the request's `_userId` as `cancelRequestedBy`, unless it holds one; it is stopped by its worker ([Cancellation](#cancellation)) | `true`, or `false` if it left `running` first |
| terminal | none | `false` |

**Reply:** `job:cancel-ok` with `{ response: { cancelled } }`
([`JobCancelResult`](../definitions/schemas/components/schemas/job_cancel_result.ml)): whether the
dispatcher acted on the job, which for a running one means accepted, not stopped. A store error is
`job:cancel-failed` with the store's message and no code, which a client rejects
([`definitions/tables/errors/codes.ml`](../definitions/tables/errors/codes.ml) `busRequest`).
*Held by `sdk/wire/job-cancel-outcomes`, `sdk/live/job-stalled`.*

### `job:cancel`

A worker's confirmation that it stopped the job. Reads `jobId`
([`JobCancelCommand`](../definitions/schemas/components/schemas/job_cancel_command.ml)). A `pending` or
`running` job moves to `cancelled`. Its `cancelledBy` is the running record's `cancelRequestedBy`, who
asked for it to stop. The payload's `completedUnits` and `unitCursors` are not read
([Known defects](#known-defects)). No reply: the dispatcher concludes the job
([`job:conclude`](#jobconclude)).

**Where the record does not hold who asked, `cancelledBy` is absent.** That is so of a `job:cancel`
handled before the request it answers is recorded, of one for a job whose retry dropped who asked
([Known defects](#known-defects)), and of one from a worker nobody asked. The worker is not named
instead: it stopped the job, which does not say who asked for that.

### `job:status-requested`

Reads one job. Reads `jobId`
([`JobStatusRequest`](../definitions/schemas/components/schemas/job_status_request.ml)).

- No record, or one of a job the queue [keeps no longer](#periodic-work): `job:status-failed`, the
  refusal `job-not-found`, with `code: "not-found"`.
- A store error: `job:status-failed` with the store's message, no code.
- Otherwise `job:status-result` with `{ response }`
  ([`JobStatusResult`](../definitions/schemas/components/schemas/job_status_result.ml)): the job as
  the queue holds it, a [`Job`](../definitions/schemas/components/schemas/job.ml), whose `status`
  says which of the fields of [the record](#the-job-record) it carries. Its `metadata` is whole, the
  retry count and the checkpoint among it, and so are its params, what the dispatcher added
  included, but that a `yield` job's are given without their `context`, as
  [`job:queued`](#jobqueued) gives them: a status says what the job was asked to make, and not
  what it reads to make it.

A job that has ended is readable for as long as the queue keeps it, a day ([Periodic work](#periodic-work)).

#### Following a job

A follower says first what the queue answered its `job:create` with: the job's id
([`JobCreatedResult`](../definitions/schemas/components/schemas/job_created_result.ml)). It says so before
anything else of the job, a frame that reached the client ahead of the reply among them. The id is
how the follower's caller names the job from then on: to `job:cancel-requested` and to
`job:status-requested`.
*Held by `sdk/live/job-created`.*

**A follower is told how its job goes, and never asks because time has passed.** It reads five
channels: `job:report-progress`, `job:complete`, `job:fail` and `job:conclude`, which say what happens
to the job as it happens, and [`job:announce`](#jobannounce), which gives the job as the queue holds it
after each change. It reads an announcement as it reads a status. `complete`, `failed` or `cancelled`
is the job's end, reported as the frame would have been, so a follower learns the end though the frame
that said it never came. `pending` and `running` are not reported: progress and setbacks are the
frames' to say. Of two copies of the job, announced or asked for, the later is the one with the higher
`metadata.revision`. One that is no later than what the follower was told changes nothing.
*Held by `sdk/live/job-announced`, `definitions/tables/client/state_units.ml`.*

All five are passing frames: a stream that is down when one is published does not carry it later, and
nothing redelivers it ([TRANSPORT-CONTRACT.md](./TRANSPORT-CONTRACT.md#delivery)). So a follower asks
for the job's status (`job:status-requested`) when it may have missed something, and at no other time:

- its stream opened again after a drop;
- it refused a frame on one of the five channels, which may have been this job's;
- its reader fell behind and lost frames, in an SDK whose readers can;
- the queue let go of its job, which an announcement with no `job` says. The status says so too, and
  ends the follower.

A follower that begins while its stream is not open asks nothing when it opens: `job:create` waits for
that opening ([TRANSPORT-CONTRACT.md](./TRANSPORT-CONTRACT.md#requests)), so nothing was said of the job
before it.

It has one ask unanswered at a time. Whatever has it ask meanwhile has it ask once more when that one is
answered or has failed, and what has it ask before the job has its id has it ask once the job does.
*Held by `sdk/live/job-across-drop`, `sdk/live/job-failed-unheard`, `sdk/live/job-cancelled-unheard`,
`definitions/tables/client/state_units.ml`. That a reader that fell behind has its follower ask is held by
no case.*

An ask for the job's status that fails is made again after `jobAskAgainMs`
([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)) when its code
is one the `follow` rule names ([`definitions/tables/retry/rules.ml`](../definitions/tables/retry/rules.ml)): a
reply that did not come in time, an answering service not yet connected, a limit, a gateway that
could not be reached. When something else has the follower ask before then, it asks at once, and not
again after the wait. Any other failure ends the follower with its code, a
[`DelegationFailureCode`](../definitions/schemas/client/types/delegation_failure_code.ml): asking again
cannot mend it, and a follower that asked forever would never say so. A record deleted by
retention is such a failure. The job is not cancelled: the follower is what ends.
*Held by `definitions/tables/retry/cases.ml`, `definitions/tables/client/state_units.ml`.*

A follower reads its job's completion as its verb's, whichever way it learns of it: a
`job:complete` frame states its `jobType`, and the job as the queue holds it its `metadata.type`, with a
`result` that must be that verb's. A completion that is another verb's is not this job's. The follower
ends with an error, and does not report the job as failed.

A follower reports how its job ended under the codes every SDK shares
([`definitions/tables/errors/codes.ml`](../definitions/tables/errors/codes.ml), `job`). A `job:fail`
whose `willRetry` is `true` is not an end, of a `mark` job or of a `yield` job: the follower reports the
setback, asks for nothing, and keeps following. Any other `job:fail`, and a job that the queue holds as
`failed`, end it as `job.failed`, with the worker's message; one it holds as `cancelled` ends it as
`job.cancelled`. A `job:conclude` is read as the end it names: one whose `outcome` is `cancelled` ends
it as `job.cancelled`, and one whose `outcome` is `failed` is read as the `job:fail` it stands for,
which its payload also is: a setback while `willRetry` is `true`, reported as that `job:fail`, without
what a `job:fail` does not name, and otherwise an end as `job.failed`, with its `failureClass`
([`compiler/lib/jobs_rules.ml`](../compiler/lib/jobs_rules.ml) holds that it is one).
*Held by `sdk/live/job-failed`, `sdk/live/job-failed-unheard`, `sdk/live/job-cancelled`, `sdk/live/job-cancelled-unheard`, `sdk/live/job-swept`.*

A follower of a job that yields a resource gives up on one that runs and says nothing for its stall
deadline: it asks for that job to be cancelled and ends as `job.stalled`. The deadline is
`generationStallFloorMs`, or `generationStallPerTokenMs` for each token asked for when that is
longer, unless its caller states one. **It runs only while the job does:** from a later copy of the job
that says `running` until a setback, or a later copy that says `pending`. While it runs, each later copy
and each report of progress starts it over. A report does not start it when it is stopped: channels
have no order between them, so a report may be of an attempt that is over. A job that waits for a worker,
the first time or to be tried again, is not given up on however long it waits: it is the queue's, and
its place there is not the follower's to take.
*Held by `sdk/live/job-stalled`, `sdk/live/generation-retried`, `definitions/tables/client/state_units.ml`.*

A frame on one of the five channels that the follower's reading refuses, its transport refusing the
frame or its payload not being its channel's
([`definitions/tables/bus/frame_cases.ml`](../definitions/tables/bus/frame_cases.ml)), names no job: it may be this job's or
another's. The follower reports it as `refused`, naming the frame's channel and the member and
reason of its fault, and goes on following. It reports none before it has said what the queue
answered: one that reached the client first is held, as the job's own frames are, and reported then,
in the order it came. It is no word of the job, and does not start the stall deadline. The follower asks
for the job's status, and learns from it an end whose frame was refused.
*Held by `sdk/live/job-refused-progress`, `sdk/live/job-refused-completion`.*

#### Following every job

A client that shows what a knowledge base's jobs are doing holds them all as one value, a
[`JobsState`](../definitions/schemas/client/types/jobs_state.ml): every job the queue has, whoever
asked for it, the open ones and each that ended, for as long as the queue
[keeps it](#periodic-work). It is what the `jobs` unit of
[`definitions/tables/client/surface.ml`](../definitions/tables/client/surface.ml) gives, for the
knowledge base or for one resource. It rests on the queue's word alone,
[`job:list-requested`](#joblist-requested) and [`job:announce`](#jobannounce), and reads nothing a
worker says, since what the queue takes of that is announced.

- **Of two copies of a job it holds the later,** by `metadata.revision`, whichever way each reached
  it.
- **It lists the jobs when its stream opens,** the first time and each time after a drop: an
  announcement is a passing frame, and one missed is not sent again
  ([TRANSPORT-CONTRACT.md](./TRANSPORT-CONTRACT.md#what-repairs-a-passing-frame)). It asks for pages of
  200 jobs, one after another, and holds each page's jobs as they come. Once the list is whole it asks
  for nothing while its stream stays open: each change is announced to it.
- **It lets go of a job when the queue has.** An announcement says so, at the next
  [retention](#periodic-work) pass, and a page that was on its way does not bring the job back. A whole
  list that lacks the job says so too, unless the job was announced after the listing began: it may have
  been made once its page had been read.
- **It lists again when it cannot read an announcement,** which may be of any job. Whatever has it list
  again while it is still listing, or waiting to, begins the listing over at once, from the first page.
  An answer to what it had asked before is not read.
- **A listing that fails is told, as the state's `failure`,** and the jobs stay as they were last known.
  When its code is one the `follow` rule names
  ([`definitions/tables/retry/rules.ml`](../definitions/tables/retry/rules.ml)) the client lists again
  after `jobAskAgainMs`. Any other failure is one that asking again would not mend: the client lists
  when its stream next opens, or at the next announcement it cannot read. The `failure` goes once a
  listing is whole.

*Held by `definitions/tables/client/state_units.ml`.*

### `job:list-requested`

Lists the jobs the queue has, a page at a time: the open ones, and each that ended, for as long as the
queue [keeps it](#periodic-work). Reads `limit` (1 to 200), which every request states, `after` and
`resourceId` ([`JobListRequest`](../definitions/schemas/components/schemas/job_list_request.ml)).

- A store error: `job:list-failed` with the store's message, no code.
- A page that cannot be sent: `job:list-failed`, the refusal `list-not-sent`, no code, once the
  transport gives up.
- Otherwise `job:list-result` with `{ response }`
  ([`JobListResult`](../definitions/schemas/components/schemas/job_list_result.ml)): `jobs`, the page;
  `total`, how many jobs the queue has; the `limit` asked for; and `next`, where the page after this one
  begins. Each job is as [`job:status-requested`](#jobstatus-requested) answers it, so a `yield` job's
  params are without their `context`.

The jobs are in the order they were asked for: oldest `metadata.created` first, and by id among
equals. With a `resourceId`, the jobs and the `total` are those whose `params.resourceId` it is. A
resource with no job, or one the knowledge base does not hold, has an empty list.

**A page begins at a place, and not at a count.** The first request states no `after`. Each one after it
states the `next` of the page before, a
[`JobPosition`](../definitions/schemas/components/schemas/job_position.ml): the place just after one job
in that order, the last that page gave or passed over. A page with no job after that one has no `next`,
however many jobs it gave. A place stays where it is when jobs before it are deleted, as many may be
between two pages, and it need not be one where the queue still has a job, so no job is passed over
because another went. A job asked for meanwhile comes last.

**A page has as many jobs as one message can carry, up to its `limit`.** A message is the body of a
`POST /bus/emit`, and carries at most its `x-xynolog-limits.maxBodyBytes` in the gateway's
[API](../definitions/gateway/paths/emit_on_bus.ml). So a page with a `next` may have fewer jobs than its
`limit`, or none, and only one with no `next` is the last. A job too large for a message by itself is in
no page: the page goes on past it, and `total` counts it.

A client that keeps a list of jobs opens its stream first and lists second
([Following every job](#following-every-job)).
*Held by `dispatcher/status`, `dispatcher/clocks`.*

## What the dispatcher emits on its own

### `job:queued`

**A wake-up, not a reservation.** It tells idle workers that there may be something to claim. It
reserves nothing: a claim names what it takes and no job, so the job a worker receives may differ
from the one it was woken for, and workers may be woken for one job any number of times.

Payload ([`JobQueuedEvent`](../definitions/schemas/components/schemas/job_queued_event.ml)): `jobId`,
`jobType`, `resourceId` (the job's `params.resourceId`), `userId`, the requester, and `params`: the
job description less the job's input. A `mark` job's params are given whole, as it was created, and so
are those of a job for an anchored text. Those of a job for a resource are given without its `context`
([`YieldJobRequest`](../definitions/schemas/components/schemas/yield_job_request.ml)). Nothing the
dispatcher added to the params is given, so a tagging job's carry no `schema` and a `yield` job's no
`annotationId`. A claim's filters are compared with this description, so the first-party worker
checks it against its own claim and asks only when it would be handed something. Registry kind
`event`, audience `declared`: it reaches the clients that name it, which are workers.

It is emitted:

- each time the store delivers the job to the dispatcher while the job is `pending` — after
  admission, after a retry, and when a restarted dispatcher receives the deliveries its predecessor
  held ([Storage](#storage)) — once the dispatcher has found that its resource has what it needs;
- for a job that was [kept back](#what-a-job-needs), at the look that finds that its resource has what it
  needs, and not at the tick that comes next;
- on each [wake-up tick](#periodic-work), for one pending job of each kind that waits.

**None is emitted for a job no claim is given:** one that is kept back, and one of a rule's while the rule
[pauses](#when-a-rule-pauses).

**A kind, for the tick, is what a claim can name:** a `mark` job's motivation, a `yield` job's `yields`, and
beside it the `mediaType` of one for an anchored text. One wake-up of a kind is enough, however many of its
jobs wait, since a worker that is woken goes on claiming until it is declined. It is for the job of that
kind that a claim would be given.

Workers do not depend on it to find work: a worker claims whenever it is idle — at start, after
finishing a job, on reconnect — and parks only when the claim is declined `none-pending`. `job:queued`
is what un-parks it.

### `job:assign`

The dispatcher's own record of an accepted claim, emitted immediately after each `job:claimed`,
under the dispatcher's identity. Payload
([`JobAssignCommand`](../definitions/schemas/components/schemas/job_assign_command.ml)): `jobId`,
`jobType`, `yields` (the job's `params.yields`, on a `yield` job and no other), `resourceId` (the
job's `params.resourceId`), `holder` (the claimant's `_userId`), `requester` (the record's
`metadata.userId`) and `rule`, the record's, on a job a rule asked for. Registry kind `command`, audience `declared`. The Stower records it as
`job:assigned` on the resource's log, which is what lets a later write citing the job be checked
against its holder and attributed to its requester. It is emitted for every claim, a retry's
included, and carries no attempt number.

### `job:conclude`

The dispatcher's word that it concluded a job itself, where no worker's `job:complete` or `job:fail`
says so. It is emitted once the transition is written, under the dispatcher's identity, and not again
([Known defects](#known-defects)). Payload
([`JobConclusion`](../definitions/schemas/components/schemas/job_conclusion.ml)): `jobId`, `jobType`,
`resourceId` (the job's `params.resourceId`), `requester` (the record's `metadata.userId`) and
`outcome`, which says which of these it is:

| `outcome` | Emitted when | Also carries |
|---|---|---|
| `cancelled` | a job moves to `cancelled`: a pending one on `job:cancel-requested` or `job:cancel`, a running one on `job:cancel` | `cancelledBy`, the record's, when it has one; `rule`, the record's, on a job a rule asked for |
| `failed` | the [dead-worker sweep](#periodic-work) concludes a running job, retried or not | `attempt`, the one concluded; `error` and `failureClass`, the sweep's; `willRetry`, whether it was put back to `pending` |
| `failed` | [what a pending job needs will not come](#what-a-job-needs) | `error` and `failureClass`, the record's; `willRetry`, `false`; no `attempt`, since no worker had the job |

Registry kind `event`, audience `everyone`: a client following a job hears its end however it came,
and a resource's viewers filter by `resourceId`. The Stower records it in the resource's stream, as
`job:cancelled` or as `job:failed` ([ARCHIVIST.md](ARCHIVIST.md#vocabulary-profiles-and-jobs)), and
the dispatcher does not subscribe to it, so it never reaches the queue as a `job:fail` of its own. A
frame that lost the race for a job concludes nothing: only the one whose transition was written does.

### `job:announce`

How a job stands, told to everyone as it changes. Payload
([`JobAnnouncement`](../definitions/schemas/components/schemas/job_announcement.ml)): `jobId`, and
`job`, the job as [`job:status-requested`](#jobstatus-requested) answers it. One with no `job` says that
the queue has let go of it: a status answers `job-not-found` from then on. So an announcement says what a
status would. Registry kind `event`, audience `everyone`: a client that follows one job filters
by its id, and a resource's viewers by its `params.resourceId`. Only a principal whose token carries
`xynolog-service` may emit it.

It is emitted:

- **when a change of the job is written** ([The state machine](#the-state-machine)): the job admitted,
  claimed, its progress recorded, its stop asked for, put back to `pending`, or ended, whoever or
  whatever did it. A checkpoint is not announced;
- **when the queue lets go of the job,** by [retention](#periodic-work);
- **when the store delivers the dispatcher a job it has not announced as the job stands**
  ([Storage](#storage)). So a dispatcher that starts tells again of every job that has not ended, and
  of each whose end the one before it wrote and did not announce.

**It carries the job as it stands when it is sent,** not what changed. So a job may be announced again
with nothing changed, and two changes that come close together may be announced as one, the later. Two
that carry the job are not ordered: `metadata.revision` says which is the later
([The job record](#the-job-record)).

**That the queue has let go of a job is the last said of it.** It has no revision to be known as the later
by, so the dispatcher sends it only once every other announcement of that job is answered. One that came
after it would give the job back to a client, and nothing would say again that it is gone.

**The end of a job is announced at least once, and so is its letting go.** An announcement the gateway
does not take is sent again, with the job as it stands by then, when the dispatcher next extends its
leases, and the lease of a job that has ended is kept until its end is announced, or its letting go. A
letting go is sent again at the next retention pass. A job too large for
[a message](#joblist-requested) is the exception: its changes are not announced, as it is not listed, and
its letting go is.

A client whose stream is down when a job is announced is not told later. How it learns what it missed
is in [Following a job](#following-a-job) and [Following every job](#following-every-job).
*Held by `dispatcher/announce`, `dispatcher/clocks`, `dispatcher/restart`.*

## What the dispatcher asks for itself

**A rule says what should exist, and which kind of job makes it.** Where it does not exist, the dispatcher
asks for that job. The rules are built in, and
[`definitions/tables/dispatcher/rules.ml`](../definitions/tables/dispatcher/rules.ml) states them. There is
one:

| Rule | What should exist | The job that makes it |
|---|---|---|
| `resource-text` | its text, of each resource that is not archived | a `yield` job that yields `anchored-text` |

**How a resource comes to its text is its display's media type's to say,** as the `textSource` of
[`definitions/tables/media_types/registry.ml`](../definitions/tables/media_types/registry.ml), and the rule
names no type. The type is taken without its parameters and in lower case, since the record has it as it was
given: `application/pdf; version=1.7` is a PDF's.

| `textSource` | The resource's text | Asked for |
|---|---|---|
| `decode` | its own bytes, which are there with the resource | nothing |
| `derived` | an [anchored text](ARCHIVIST.md#the-http-surface) read from the bytes its display has now, as its `contentChecksum` says. A decline is one: it says why there are no words. It does not matter who added it, or with what it was read | its text, where it has none |
| `none` | it has none | nothing |

**The job is like any other,** and is claimed, retried, cancelled and announced as any. It is told apart by
three things of its record:

- `metadata.rule` is the rule's name. It is on the job's `job:assign` too, and on the `job:conclude` of its
  cancellation, so the record keeps it. No `job:create` can state it.
- `metadata.userId`, the requester, is whom the job is for: the `creator` of the first event of the
  resource's log, its `yield:created` or its `yield:cloned`. So what an agent or a rule goes on to do for
  somebody's resource is done in that person's name, and `rule` says that they did not ask for it.
- `metadata.id` is [derived](#the-id-of-a-job-a-rule-asks-for).

Its params are those of a job for an anchored text: `mediaType`, the type so taken, `contentChecksum`, the
display's, and the `resourceId`. It states no `replaces`: it is asked for where those bytes have no text.

### When the dispatcher looks

**It acts on what is so, and never on having seen something happen.** It *looks at a resource*: it compares
the rule with what the record holds of the resource now, with the jobs the queue has, and with what the
resource's log tells of jobs. So a resource that was uploaded, copied, brought in by git, taken out of the
archive, or there before there was such a rule is one case, and it keeps nothing of its own of what it has
done.

| It looks | When |
|---|---|
| at one resource | when an event of its log comes that [`definitions/tables/dispatcher/followed.ml`](../definitions/tables/dispatcher/followed.ml) names, and when a job ends that it waited for |
| at every resource that is not archived | when its stream opens, the first time and each time after; and with [retention](#periodic-work), for what it was never told of |

**A look at everything** reads the list of the resources, `archived` `false`, 200 at a time, and the log of
no resource but one that lacks its text. It asks for the oldest resource's text first, so that the newest
resource has the newest job.

**The reads** are requests to the Archivist over the bus, as the dispatcher's own:
`browse:resources-requested`, `browse:resource-requested` and `browse:events-requested`. What could not be
read is read again at the next [wake-up tick](#periodic-work), and until then nothing is asked for on a
guess. So when the Archivist has been away, the dispatcher goes on within a tick of its return.

**A look is beside the queue, and not in its way.** While one runs, waits or fails, the ten channels are
answered as they are otherwise. An Archivist that is away stops the rules, and keeps back the jobs that need
something of a resource it was not asked about; every other job is admitted, claimed and ended as before.

### What it finds

The first of these that holds of a resource says what the dispatcher does:

1. **It is archived, its text is there, or it has no display, or one of a type that has none.** Nothing.
2. **A job for the text of these bytes is open,** `pending` or `running`, whoever asked for it: one whose
   `contentChecksum` is the display's. **Or the job that made the resource is,** the one its `yield:created`
   cites in `jobId`, while the display has the bytes that event says, since a job that makes a resource gives
   it its text ([WORKER-SERVICE.md](WORKER-SERVICE.md#giving-a-resource-its-text)). The dispatcher waits for
   that job, and looks again when it has ended, however it ended.
3. **It has asked before, for a text of these bytes.** It goes through its own jobs for them, by
   [their ids](#the-id-of-a-job-a-rule-asks-for), from number 1 up. How one stands is as the queue has it,
   or, where the queue has it no longer, as the resource's log tells:

   | That job | Then |
   |---|---|
   | nothing is known of it | it is asked for |
   | completed as `other-content` or `content-unrecorded`, and an event of the log has given the display these bytes since the job last started | the next number, at once. The file was another one when the worker looked, so nobody has read these bytes. This is no failure, and is not counted as one |
   | completed otherwise, and left no text; was cancelled; or failed as `deterministic` or `withheld` | the text is not asked for again, for these bytes |
   | failed as `transient`, or with no class | the next number, once `askAgainMs` has passed since it ended. After `failuresCount` such failures the text is not asked for again, for these bytes |
   | a worker had it, the log has no last end of it, and the queue does not have it | the next number, at once. The queue was lost while the worker had the job. The Archivist takes a job's text from the worker its log first names and no other, so the job cannot be given to a second under the same id. This is no failure, and is not counted as one |

A job that was still waiting when the queue was lost is one nothing is known of, and is asked for again
under the same id. New bytes are a new thing: a job for the bytes before them is not waited for, and what
became of one says nothing. Bytes that the display had before, and has again, have the text they had.

**An event gives the display its bytes** when it is a `yield:updated` whose `contentChecksum` is theirs, or adds
a display whose `checksum` is. It is held against the job's last `job:started`, and not against its end, since
the bytes can come back between the worker's look and the job's end. The log alone tells of both. Each new ask needs such an event after the
start of the job before it. So a file that somebody changed by hand, which no event tells of, is not asked for
again.

Whoever wants a text that the rule has given up on asks for it, as for any job.

[`definitions/tables/dispatcher/look_cases.ml`](../definitions/tables/dispatcher/look_cases.ml) has each of
these, case by case, and what then becomes of a `mark` job on the resource. A dispatcher runs it through what
decides, with neither a record nor a queue behind it. `askAgainMs` and `failuresCount` are the rule's own, a
day and 3.

### The id of a job a rule asks for

**The id is derived from what is asked for:** the rule, the resource, the checksum of its display's bytes,
and the number, `1` for the first time. How is in
[`definitions/tables/jobs/id_cases.ml`](../definitions/tables/jobs/id_cases.ml), with cases. So:

- two asks for one thing meet in the queue. Admission creates a record or fails because the id exists
  ([Storage](#storage)), so a dispatcher that stopped as it asked asks for nothing twice;
- once the queue has let go of a job, the resource's log still says how the job of that id ended;
- no event says what it was asked for, or needs to.

A job somebody asks for has a random id.

### When a rule pauses

**After `pauseAfterCount` of a rule's jobs in a row have ended as `failed` for a passing reason,** as
`transient` or with no class, of whatever resources, none of the rule's jobs is given to a claim until the
next hourly look at everything. So a worker that is broken does not use up what may be tried of every
resource in an afternoon. A job of the rule's that ends in any other way begins the count again. The jobs
stay in the queue, `pending`. What people asked for is given out all the same, and so is a text that
[somebody's job waits for](#in-what-order): a worker is woken for it as soon as one does. The count is kept in
memory alone, and a dispatcher that starts begins again.

**What it logs.** One line for each job it asks for, `A job asked for by a rule`, with the rule, the
resource, the job's id and number, and how the job before it ended, where there was one. One for each resource whose text it will not ask for
again, `A rule has given up`, with the job that was the last. One when a rule pauses, `A rule pauses`, and one
when it goes on, `A rule goes on`. Its gauge `xynolog.job.rule.resources` counts the resources that lack
their text, by what it does about each.
*Held by `dispatcher/rules`.*

## What a job needs

**A kind of job may need something of its resource before a worker can do it.**
[`definitions/tables/jobs/needs.ml`](../definitions/tables/jobs/needs.ml) says what each needs:

| Job | Needs |
|---|---|
| `mark` | its resource's text, as [the rule for texts](#what-the-dispatcher-asks-for-itself) has it |
| `yield`, whichever it yields | nothing |

A need belongs to the kind of job. No caller states it, and nothing on the wire does.

**A job whose resource lacks what it needs is kept back.** It is `pending`, is given to no claim, and no
worker is woken for it. In all else it is as any pending job: the dispatcher holds its message, it is
announced and listed, it can be cancelled, and it outlasts a restart. Whoever wants to know what it waits for
looks at its resource, whose text is not there.

**What it needs is the text of the bytes its resource has now.** A text of bytes the display had before lets
no job go when it comes, and what becomes of a job for one ends none.

**Not knowing counts as lacking.** Until the dispatcher has read its resource, a job that needs something of
it is kept back, so also where the resource turns out to be its own text.

Each time such a job comes to be `pending` — admitted, put back after a failure, or delivered to a dispatcher
that starts — the dispatcher looks at its resource, by the rule first, so that a text nobody has asked for yet
is asked for. Then:

| The resource | The job |
|---|---|
| has its text, a decline among them | a worker may have it. A decline is for the worker to report ([WORKER-SERVICE.md](WORKER-SERVICE.md#declines)) |
| has no display, or one of a type that has no text, or is none the record has | the same: the worker fails it, and says why |
| has none, and [a job that makes it is open](#what-it-finds), or is asked for now | is kept back |
| has none, and none is being made | ends |

**A need asks for nothing.** A rule does, or a person.

**What will not come ends the job.** The dispatcher moves it from `pending` to `failed`, with the class
`deterministic` and one of these errors, which
[`definitions/tables/dispatcher/messages.ml`](../definitions/tables/dispatcher/messages.ml) states, and says so
with [`job:conclude`](#jobconclude):

| Error | When |
|---|---|
| `text-failed` | the job that was to make the text failed, and none is asked for again now. It has that job's id and error. A failure for a passing reason is one too: the text is asked for again after `askAgainMs`, and the job does not wait so long |
| `text-cancelled` | that job was cancelled |
| `text-not-left` | that job completed, and the resource has neither a text of its display's bytes nor a decline |
| `text-archived` | the resource is archived, has no text, and no job for one is open |

**It ends no job by a resource it read too early.** A text is recorded before the job that made it ends. So
the dispatcher first learns how that job ended, and then reads the resource, again if it has read it already:
a text that came between the two is found, and the job goes to a worker.

**The dispatcher is told, and asks nobody again and again.** A job that is kept back is looked at when an
event says that its resource has a file more or is otherwise changed, and when the job ends that was to make
the text, whichever comes first. The second is enough by itself, since the Archivist publishes an event once
([ARCHIVIST.md](ARCHIVIST.md#facts)). The look that finds the text there
[wakes a worker](#jobqueued) at once. Whoever asked for the job is told of its end as of any job's, by its
announcement.

**What it logs.** `A job kept back`, with the job, its resource and what it lacks, once each time the job
comes to be kept back; and `A job let go`, with the same, when a worker may have it. Its gauge
`xynolog.job.queue.kept_back` counts those it keeps back.
*Held by `dispatcher/needs`, `sdk/live/job-ended-unclaimed`.*

## Periodic work

The intervals below are the document's `timing`; the values shown are the ones the launcher writes.

| Work | Every | What it does |
|---|---|---|
| Wake-up tick | 30 s | emits `job:queued` for one job of [each kind](#jobqueued) that waits, and looks again at each resource [it could not read](#when-the-dispatcher-looks) |
| Dead-worker sweep | the same tick, after the wake-ups | concludes each `running` job whose liveness time is 30 minutes or more in the past |
| Retention | 1 h | lets go of each job whose `completedAt` is more than 24 hours in the past, and of each record that does not decode whose last write is: announces it, then deletes the record |
| Look at everything | with retention | [compares each rule with the record](#when-the-dispatcher-looks), and ends the [pause](#when-a-rule-pauses) of each that pauses |

A tick that is still running when the next one is due is skipped.

**The wake-up tick is insurance, not dispatch.** A worker claims at every idle moment, so a job
admitted while every worker is busy is claimed when one finishes, whether or not one was woken for it.
What the tick covers is a wake-up lost on its way to a worker that was already parked and so has
nothing else to wake it. On a healthy stack it changes nothing. A job that is kept back does not wait for
it either: what lets the job go is [told to the dispatcher](#what-a-job-needs).

**The dead-worker sweep** treats a running job with no write for `staleRunningMs` as abandoned by a
worker that died. It concludes the job exactly as a `job:fail` would, with the error
`worker presumed dead — no progress within {minutes} minutes`, `{minutes}` being `staleRunningMs` in
minutes (`definitions/tables/dispatcher/messages.ml`'s `presumed-dead`), the failure class `transient` (nothing about
the request was judged) and no units: the job is retried if its budget allows and failed otherwise, and the checkpoint already on the record is kept
either way. Each is said with [`job:conclude`](#jobconclude), `outcome` `failed`. A worker keeps its job alive by reporting progress, once the report is recorded, or by
checkpointing.

**Retention.** The queue keeps a job for 24 hours once it has ended. After that no list gives the job
and its status is `job-not-found`, whether or not its record is still there. The next pass announces
that the queue has let go of it ([`job:announce`](#jobannounce)), and deletes the record once the gateway
has taken the announcement. So a dispatcher that stops between the two announces it again, and nobody
who hears it can list the job afterwards. A pass sends one announcement at a time, and ends at the first
the gateway does not take: what is left is the next pass's. A terminal record whose `completedAt` does
not parse as a time is one the queue keeps no longer.

**A record that does not decode** ([Storage](#storage)) says neither what state its job is in nor
when that began, so retention goes by when the broker holds the record was last written, and lets go of
it once that is more than 24 hours in the past, whatever the job was doing. It is announced by the id it
is stored under, unless that is no job's id. A job that was still waiting is lost with its record; it
could not have been claimed. The day runs from that write, and not from when a dispatcher that could
read the record was replaced: put back, it finds the jobs written within the day, and not one that had
waited longer.
*Held by `dispatcher/clocks`.*

## Checkpoints

A checkpoint is how much of a job is already done, recorded on the job so a later attempt skips it.
It has two parts, merged differently ([`checkpoint.rs`](https://github.com/xynolog/images/tree/main/dispatcher/handlers/src/checkpoint.rs)):

- **`completedUnits` is a set, merged by union.** A unit is an entity type for a linking job, a
  category for a tagging job, and the job's own motivation for every other `mark` job. A unit
  once recorded stays recorded. `completedUnits` is what says a unit is finished: a cursor never
  says so, wherever it stands.
- **`unitCursors` is merged monotonically per unit.** A cursor
  ([`UnitCursor`](../definitions/schemas/components/schemas/unit_cursor.ml)) is the furthest a unit got,
  and what it had counted when it got there. For each unit, the incoming cursor replaces the stored
  one only when its `next` is strictly greater; otherwise the stored one stays. A cursor is replaced
  whole — `next`, `size`, `found`, `emitted` and `errors` are one observation and never mixed across
  two cursors — so a checkpoint arriving late never moves a unit backward.
- **A finished unit keeps its cursor.** `unitCursors` holds a cursor for every unit a checkpoint has
  stated one for, finished or not, and the merge is one rule for every unit: nothing is dropped
  because a unit is in `completedUnits`, and an incoming cursor for a finished unit is merged as any
  other is. A worker that names a unit finished states that unit's cursor in the same checkpoint
  ([WORKER-CONTRACT L2](./WORKER-CONTRACT.md#the-lifecycle)): where the unit ended, `next` at the
  length of the text and `size` the size its last piece was cut at, with its final `found`,
  `emitted` and `errors`. A later attempt skips the unit and counts it by that cursor. The
  dispatcher reads nothing of a cursor but its `next`, and does not hold a finished unit to having
  one: a unit named finished with no cursor stated is recorded as finished, with none.
  `unitCursors` is absent from a record no checkpoint has stated a cursor for.

The same merge applies to `job:checkpoint` and to the checkpoint on a `job:fail`, whether the job is
then retried or failed. `job:cancel` does not merge its checkpoint.

## Cancellation

**A pending job is cancelled by the dispatcher**, on `job:cancel-requested` naming it or on
`job:cancel`.

**A running job is cancelled only by its worker.** `job:cancel-requested` naming a running job
records who asked, as `cancelRequestedBy`, and replies `cancelled: true`; its state does not
change. Workers may subscribe to
`job:cancel-requested` too, as the first-party worker does; a worker holding the named job may stop
and confirm with `job:cancel`, which moves the job to `cancelled`. A worker that does not stop finishes the job, which then ends
`complete` or `failed` as usual, or is retried, and then nobody has asked for it to stop
([Known defects](#known-defects)). The first-party worker stops every job, at the job's next stopping
place and not at once: it does not interrupt a generation that is under way
([WORKER-SERVICE.md § Cancellation](./WORKER-SERVICE.md#cancellation)).

**Either way, the cancellation is announced and recorded.** The dispatcher announces it as it does
every change ([`job:announce`](#jobannounce)). It emits [`job:conclude`](#jobconclude) as well, once
([Known defects](#known-defects)), and the Stower records that in the resource's stream as
`job:cancelled`, each with the record's `cancelledBy` when it has one.

## Retries

On `job:fail` (and on the sweep) a retry is allowed exactly when

```text
failureClass is neither "deterministic" nor "withheld"  and  retryCount < maxRetries
```

evaluated on the record before the failure is applied. `failureClass` is the worker's claim about
the failure ([`FailureClass`](../definitions/schemas/components/schemas/failure_class.ml)), one of three:

| `failureClass` | The claim | Retried |
|---|---|---|
| `transient` | nothing about the request was judged: a bound ran out, a provider said not now | while budget is left |
| `deterministic` | the same request cannot succeed a second time | never |
| `withheld` | the model's provider had the request and withheld its answer, by a refusal or a content filter, and withholds the same request again | never |

An absent `failureClass` is a failure nobody classified, and counts as retryable. A `withheld`
failure is told from a `deterministic` one so that whoever reads the failure can tell "the provider
would not answer" from "the job broke" without reading the error's text. The class is stated on the
`job:fail` frame or the sweep's `job:conclude`, on the `job:failed` event the Archivist records of
either
([ARCHIVIST.md](ARCHIVIST.md#vocabulary-profiles-and-jobs)), on the dispatcher's record of a job that
failed for good, and in that job's status. The dead-worker sweep, which no worker's `job:fail` tells,
states `transient`.

A worker evaluates the same predicate, on
the record it claimed, to set `willRetry` on its `job:fail`: `willRetryAfter` in the TypeScript SDK
([`claims.ts`](https://github.com/xynolog/sdk/tree/main/typescript/sdk/src/claims.ts)), and `will_retry_after` in the Rust SDK
([`claims.rs`](https://github.com/xynolog/sdk/tree/main/rust/sdk/src/claims.rs)) and the Python SDK
([`claims.py`](https://github.com/xynolog/sdk/tree/main/python/sdk/src/xynolog/claims.py)), which a held job's `fail` applies. The
dispatcher's own is the Rust SDK's. Every implementation answers
[`definitions/tables/jobs/retry_cases.ml`](../definitions/tables/jobs/retry_cases.ml) alike. With the budgets
set at admission, a job that yields a resource is never retried, since a second run makes another resource. A
`mark` job, and a job that yields an anchored text, are retried at most once.

A retried job is `pending` again with `retryCount` one higher, its checkpoint merged, and no
`startedAt`, `progress`, `cancelRequestedBy` ([Known defects](#known-defects)) or error. It is redelivered at once, with no delay, so workers are woken for it again. A
failed job keeps `startedAt`, records `completedAt` and the payload's `error`, and keeps its
`retryCount`.

## Storage

The queue lives in the messaging broker's JetStream: **a KV bucket** holding one authoritative
record per job, and **a stream** whose messages deliver jobs to the dispatcher. Every transition is a
**compare-and-swap** on the revision the broker gives the key, which is not the `metadata.revision`
the record holds: the dispatcher reads the record, checks the state the
transition needs, and writes only if nobody wrote in between; on a conflict it reads again, up to 20
times, and then fails the operation with `Job <jobId> transition failed after 20 CAS attempts`.
Admission, a rule's too, is the one write that is not a compare-and-swap: it creates the record, failing if the id
exists, and then publishes the job's message, on the subject of its type. The dispatcher creates the bucket, the stream and
the consumer where they are missing, and at each start changes a consumer that is not as it would have made
it. The exact layout — bucket, stream, subjects, consumer
and record encoding — is specified machine-readably in [`definitions/tables/jobs/storage.ml`](../definitions/tables/jobs/storage.ml).

**A stored record that does not decode** — not a
[`JobRecord`](../definitions/schemas/components/schemas/job_record.ml), an id its kind refuses included —
fails an operation that names its job, with `job <jobId>'s record: <why>`. A pass over every record
goes on past it: a claim's search, the tick's wake-ups, a look at a resource, the dead-worker
sweep, retention, the list and the queue's counts each log `A stored job record that does not decode` with its id and reason, and
take the next. Such a record is never claimed, cancelled, swept, listed or counted, and is reported at
every pass until [retention](#periodic-work) deletes it. A record that decodes but whose params are not its type's
is passed over the same way where a `job:queued` is built, by a delivery and by a claim's search:
the dispatcher logs `A job whose parameters are not its type's`, and no worker is ever woken for the
job or given it.

**A delivered message is the dispatcher's lease on the job.** The dispatcher holds each delivered
message, extends every lease every 7.5 seconds, and settles a lease when the job has ended and its end
has been announced: acknowledged on `complete`, terminated on `failed` or `cancelled`. On a retry it
returns the message for immediate redelivery, or, when it holds no delivery for the job, publishes a
new one. **The broker holds none back for want of an acknowledgement,** as the consumer's
`maxAckPending` says, so any number of jobs may wait, and a new one is delivered however many do. A
delivery for a job with no record is terminated. Any other has the job announced, unless
this dispatcher has announced it as it stands ([`job:announce`](#jobannounce)). One for a pending job
is held, and wakes workers where one may have the job ([`job:queued`](#jobqueued)); one for a running job is held; and one for a
terminal job is acknowledged, its end once announced. If the dispatcher stops, it settles nothing,
and after 30 seconds without an extension the broker redelivers its messages to the next dispatcher.
This recovers from a dispatcher's death; a worker's death is the dead-worker sweep's.

## Health

The dispatcher answers `GET /health` on the document's `port` (24105 as deployed) with `200`,
`Content-Type: application/json` and `{"status":"ok","queue":"jetstream"}`
([`DispatcherHealth`](../definitions/schemas/dispatcher/dispatcher_health.ml)). The path is matched
without its query string: `GET /health?probe=1` is answered as `GET /health` is. A request of any
other path, and a request of `/health` by any other method, is answered `404` with no body.
*Held by `dispatcher/boot`.*

It begins answering only after its boot has done everything else, in this order: authenticate as its
service account, connect the queue (within `timing.bootDeadlineMs`, 60 seconds as deployed, or exit
with status 1 so its supervisor restarts it), register the ten handlers, and attach its bus
connection's inbound and outbound paths. A `200` therefore means the queue connected and the
handlers are attached; it does not wait for the SSE subscription to open, nor for the first look at
everything, which begins when it has opened. The body does not change
while the process runs.

## Known defects

Behaviour that is a defect. Each is described as it happens; none is a rule of the
protocol.

- **A cancellation asked of a running job does not outlive its retry.** A `job:fail` that is retried,
  and the sweep's retry, drop `cancelRequestedBy` with the rest of the attempt, and the job runs
  again though someone asked for it to stop.
- **`job:conclude` is sent once.** A dispatcher that stops between the write and the `job:conclude`, or
  an Archivist whose stream is down as it passes, leaves the job's end out of its resource's record. Once the
  queue has let go of such a job of a rule's, nothing says how it ended, and its text is asked for once more. A
  client still learns of the end, from its announcement, which is sent until the gateway takes it
  ([`job:announce`](#jobannounce)), or from the job's status.
- **A claimed job can be stranded in `running`.** A `job:claimed` reply that is lost, or that arrives
  after the worker stopped waiting for it (10 seconds for the first-party worker), leaves the job
  `running` with nobody working on it; so does the refusal `job:claim` makes after the transition.
  Only the dead-worker sweep recovers it, 30 minutes later, and the recovery spends its retry.
- **No attempt fencing.** `job:complete` and `job:fail` are checked against the job being
  `running`, a `job:complete` against the job's verb and what it yields as well, and neither against the attempt. A late `job:complete` or `job:fail` from an attempt the sweep gave up on concludes the
  next attempt's record. `attempt` is on the wire and ignored.
- **`job:cancel` ignores its checkpoint and cancels pending jobs.** The `completedUnits` and
  `unitCursors` its schema says are recorded are dropped. Because it accepts a `pending` job, a late
  confirmation cancels a job the sweep has already re-queued.
- **Admission writes the record, then publishes.** When the publish fails, the reply is
  `job:create-failed` while a claimable `pending` job exists; having no message, it has no worker
  woken for it, and an announcement of it that the gateway does not take is not sent again.
- **The stream and the bucket are created if missing but never updated.** A changed setting of either
  takes effect only on a fresh broker.
- **`/health` is static.** It never reports a lost broker connection, while the launcher reads
  `queue` as live. The launcher waits 30 seconds for it; the
  dispatcher allows itself 60 seconds to connect the queue.
- **A status does not tell a job that was from one that never was.** After 24 hours a finished job
  answers `job-not-found`, as an id that never existed does.
- **A job can be too large to tell of.** `job:create` admits one that no message can carry back, and one
  may grow so as it runs, or by its end. It is in no page and its changes are not announced. A client that
  follows every job does not hold such a job, or holds it as it was last announced, `running` though it
  has ended, until its next listing. Then it lets go of it, as it does of one whose record stops decoding,
  though the queue has it still. A client that follows one such job is told of it by the job's own frames
alone: it is never told that the job is `running`, so it does not give up on one that says nothing.
- **Nothing enforces one dispatcher.** A second dispatcher on the same knowledge base admits every
  `job:create` a second time and answers every `job:claim`, claiming two jobs for one request. Only
  the deployment prevents it.
- **Outside the dispatcher: the Stower honours only the first assignment.** It checks a write against
  the first `job:assigned` for the job, so when a retry is claimed by a different worker, that
  worker's writes are refused. The dispatcher's `job:assign` for the retry is recorded but not
  consulted.
