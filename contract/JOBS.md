# Job Protocol

This document specifies the job protocol as the dispatcher implements it: the job and its
states, who asks for it and who holds it, the twelve `job:*` channels the dispatcher answers, the one it
announces every change on, its periodic work, and how it reports health. It describes current
behaviour. Behaviour that is a known defect is
not stated as a rule anywhere below; it is listed under [Known defects](#known-defects), and a rule
section that touches one says what happens and links there.

The client side of the two job types is in the flow documents: [Yield](flows/YIELD.md), whose
`yield` job makes a resource, and [Mark](flows/MARK.md), whose `mark` job annotates one. What a
worker promises is [WORKER-CONTRACT.md](WORKER-CONTRACT.md), and how one is built is in the
[`xynolog-worker` skill](https://github.com/xynolog/sdk/blob/main/skills/xynolog-worker/SKILL.md). Channel payloads
are named in [the registry](../definitions/tables/bus/registry.ml); the bus conventions this document
relies on (`_userId`, `correlationId`, audiences) are in [EVENT-BUS.md](EVENT-BUS.md). The
[dispatcher conformance suite](../conformance/ocaml/dispatcher/README.md) checks a running
dispatcher against this document.

## The dispatcher

**The dispatcher is the knowledge base's job control plane.** It holds the queue, admits new jobs,
gives each one to whoever takes it, says who that is, and says how it ended. Ids, job types, parameters and
status flow through it. It asks for no job itself, and reads nothing of the record's resources: what a
resource lacks is the [Steward](STEWARD.md)'s to see, which asks for it over the bus.
Content never flows through it: whoever does a job reads a resource's bytes on the gateway and
writes its annotations back through the bus, and the dispatcher sees neither.

It is not:

- **a worker.** It runs nothing. A job is done by whoever takes it, a person or a program.
- **the system of record.** The event log is. The dispatcher's queue is operational state. What
  becomes of a job is recorded by the Archivist, at the dispatcher's word, and
  [before the queue says so](#the-record-comes-first).
- **reachable directly.** Its only bus connection is a client of the gateway: an SSE subscription to
  its twelve channels and to the replies of what it asks (`job:append`, and the two reads an
  [admission](#jobcreate) makes), and `POST /bus/emit` for
  what it sends. It signs in as its service account, an agent, so everything it emits carries
  that account's DID as `_userId`. Apart from `/health` it has no HTTP surface. It connects to the
  messaging broker for its queue storage only; nobody else touches that storage.

**There is exactly one dispatcher per knowledge base.** It receives every frame on its channels as a
subscriber, not as one member of a competing group, so a second dispatcher would also answer every
request. Nothing in the dispatcher enforces this; see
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

**Who may emit a job channel is the bus registry's `mayEmit`.** Anybody signed in may send any of them but
three. Only a principal whose token carries `xynolog-service` may ask for a job in somebody's name and
under an id of its own ([`job:ask`](#jobask)), have an event of a job appended to the record (`job:append`),
or say how a job stands ([`job:announce`](#jobannounce)). The gateway refuses anyone else 403. No role says who may
take a job: see [Who holds a job](#who-holds-a-job) and [RBAC.md](RBAC.md).

## Who holds a job

**A job has somebody who asked for it, and somebody who holds it.** Both are principals, a person's
account or a program's alike, and the job names each by its DID. Whom it is for is
`metadata.userId`. Who holds it is `holder`, while it is `running` and once it has ended.

**Anybody may take a job that nobody holds,** unless it was asked of somebody by name (`metadata.askedOf`):
then they alone may. There are two ways. [`job:take`](#jobtake) takes one job, by its id, as somebody does
who saw it in a list. [`job:claim`](#jobclaim) asks for the next job that suits, as a program does that
works through them.

**Whoever takes a job is in an attempt at it.** The dispatcher counts a job's attempts from 1. One is open from
when somebody took the job until they end it, and it has one holder. A job that is taken again is in a new
attempt, whoever takes it.

- **What a holder says or writes names the attempt,** and counts for that attempt alone: its progress and
  checkpoints, each annotation, resource or text it makes, and the end. The dispatcher takes the first two
  and the last from the attempt's holder, while it is open. The Archivist holds what is written to the same
  ([ARCHIVIST.md](ARCHIVIST.md#attribution)). So what comes late, from an attempt that is over, changes
  nothing.
- **Its holder alone ends it,** with [`job:settle`](#jobsettle): the work is done, it failed, or they let
  go of the job. Nobody ends another's attempt, and the dispatcher does not either.
- **It lasts as long as its holder likes.** No clock takes a job back: a person may need a week, and a
  program that is gone says so when it next starts ([`job:register-workers`](#jobregister-workers)).
  Everybody can see who holds a job, since when, and when they were last heard of (`heardAt`), and can ask
  for another.
- **Anybody may ask for a job to be stopped** ([`job:cancel-requested`](#jobcancel-requested)). Its holder is
  told, and lets go of it.

### The record comes first

**What becomes of a job is an event of its resource's log before it is so in the queue.** When a job is taken,
when a stop is accepted, and when an attempt or the job ends, the dispatcher has the Archivist append the
event (`job:append`: [ARCHIVIST.md § A job](ARCHIVIST.md#a-job)). Then it writes its own record, and then it
answers whoever asked. It announces the job once that is written, and independently of the answer: either may
come first.

- **Each event says how many of the job's events the dispatcher knew when it decided.** If the log has another
  number, nothing is appended. Either way the Archivist answers with how the job stands by the log, and what
  was made for it. From that the dispatcher learns what it did not know, writes it to its own record, and
  decides again.
- **An assignment that the queue did not have was told to nobody,** since the answer comes after both. The job
  still waits, and whoever takes it next is in the attempt after that one.
- **Where the Archivist does not answer in time, or cannot write the event, nothing is so.** The request is
  refused with `code: "peer-unavailable"`, and so is every other that needs the record while that one waits.
  Whoever sent it sends it again. In time is less than `jobClaimTimeoutMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)), the least a client waits
  for the dispatcher.
- **Where the Archivist does not hold the job's resource,** the job ends as `failed`, with the Archivist's words
  as its `error`, and is recorded nowhere, since there is no log to record it in. A claim that comes to such
  a job goes on to the next.
*Held by `dispatcher/record`, `archivist/jobs`.*

### What is asked for twice is so once

**Every request about a job may be sent again,** and is, by a client that has no answer
([`definitions/tables/retry/rules.ml`](../definitions/tables/retry/rules.ml)'s `follow`). An answer says
whether what was asked is so, by this request or already, and gives the job as it stands. So the second of
two has the answer the first would have had, and changes nothing. If the job waits, it is announced again.
*Held by `dispatcher/again`.*

## The job record

A job is one record, keyed by its id. What everybody is given of it is a
[`Job`](../definitions/schemas/components/schemas/job.ml), the same in an answer, in a list and in an
announcement.

| Field | Present | Value |
|---|---|---|
| `status` | always | `pending`, `running`, `complete`, `failed` or `cancelled` |
| `metadata.id` | always | `job-` followed by 32 lowercase hexadecimal digits, which come from what is asked for ([`job:create`](#jobcreate), [`job:ask`](#jobask)) |
| `metadata.type` | always | the [`JobType`](../definitions/schemas/components/schemas/job_type.ml): `mark` or `yield` |
| `metadata.userId` | always | the requester, whom the job is for: the `_userId` the gateway stamped on the `job:create`, or the `requester` of the `job:ask` |
| `metadata.askedOf` | on a job asked of somebody by name | who alone may take it |
| `metadata.rule` | on a job a rule asked for | the rule's name, the `rule` of the `job:ask` ([`JobRule`](../definitions/schemas/components/schemas/job_rule.ml)). A job without one was asked for by its requester |
| `metadata.created` | always | ISO-8601 time of admission |
| `metadata.revision` | always | how many times the record has been written: `1` at admission, and one more at every write after it |
| `metadata.retryCount` | always | attempts that failed and were to be tried again; `0` at admission |
| `metadata.maxRetries` | always | the retry budget of its kind of job: [`definitions/tables/jobs/budgets.ml`](../definitions/tables/jobs/budgets.ml) |
| `metadata.completedUnits` | after a checkpoint | units finished in any attempt ([Checkpoints](#checkpoints)) |
| `metadata.unitCursors` | after a checkpoint that states a cursor | the furthest each unit begun got, and what it had counted there ([Checkpoints](#checkpoints)) |
| `params` | always | the job's params as the dispatcher holds them ([Admission](#jobcreate)), without the `context` of a job that makes a resource |
| `attempt`, `holder` | once somebody took the job, but on a `pending` one, and on one that was cancelled, or failed for want of its resource, while it waited | the attempt that is open, or was the last, and who holds it or held it |
| `startedAt` | with `attempt` | ISO-8601 time they took it |
| `heardAt` | `running` | ISO-8601 time the dispatcher last took a report of progress or a checkpoint in this attempt, or gave the job out. Nothing goes by it: it is for whoever looks at the job |
| `worker` | `running`, claimed | the registered worker that claimed it. Absent when somebody took it by its id |
| `progress` | with `attempt` | the last recorded progress report; `{}` until there is one. An ended job keeps its last |
| `lastAttempt` | `pending` and `running`, once an attempt is over that was not the job's end | that attempt: its `attempt`, its `holder`, `endedAt`, and the `error` and `failureClass` of one that failed. One without an `error` was given back |
| `cancelRequested` | once a stop is asked for | who asked, `by`, and when, `at`. On every `cancelled` job |
| `completedAt` | `complete`, `failed`, `cancelled` | ISO-8601 time the job ended |
| `made` | `complete`, `failed`, `cancelled`, once the record says that something was | what was made for the job, by the record ([`JobMade`](../definitions/schemas/components/schemas/job_made.ml)): how many annotations are there, the resource, or the checksum of the anchored text |
| `result` | `complete`, when its holder gave one | what the holder says of the work ([`JobResult`](../definitions/schemas/components/schemas/job_result.ml)). A person need give none |
| `error` | `failed` | why the job failed: its last holder's words, or the dispatcher's |
| `failureClass` | `failed`, when the failure was judged | [the class](#retries) of that failure |

**What stands beside the job is for its holder alone,** and for the dispatcher. The `context` a job is to
make a resource from is given in the answer to whoever takes it, and nowhere else. How many of the job's
events the log has, and what was made for it so far, is what the dispatcher last heard from the Archivist
([`JobRecord`](../definitions/schemas/components/schemas/job_record.ml)).

**Of two copies of a job, the one with the higher `metadata.revision` is the later,** whichever came
last. Every write of the record adds one to it, a checkpoint's and that of `cancelRequested` among
them. A client is given copies of a job by an answer, a list and an announcement, and across channels
there is no order ([TRANSPORT-CONTRACT.md](TRANSPORT-CONTRACT.md#order)). It is the
record's own count, and not the revision the broker gives the key ([Storage](#storage)).

There are exactly five states. There is no `claimed`, `retrying` or `declined` state: taking a job is
`pending → running`, and a job that is tried again or was given back is `pending`, with a `lastAttempt` that
says which. Nor is there one for
a job that [waits for a text](#what-a-claim-passes-over): it is `pending`, and nothing in its record says so.

**No job is too large to be told of.** `job:create` refuses one that no message could carry, with its
`context` and with all it can gain by its end: a progress, a cursor for each of its units, a last attempt,
the longest `error` and a result ([`job:create`](#jobcreate), check 6). What its holder says of it is then
kept within that room. There is enough for a report of progress and for a result that each say all there is
to say of every unit of the job. A larger [report](#jobreport-progress) is not recorded, a larger
[result](#jobsettle) is refused, and a [checkpoint](#checkpoints) is recorded of the job's own units alone.

### The state machine

| From | To | Trigger | Recorded in the queue | Appended to the log first |
|---|---|---|---|---|
| — | `pending` | `job:create` or `job:ask`, admitted | a new record, with `askedOf` or `rule` where it was given | nothing |
| `pending` | `running` | `job:take`, or `job:claim` | `attempt`, `holder`, `startedAt`, `heardAt`, `worker` on a claim, `progress: {}` | `job:assigned` |
| `running` | `running` | `job:report-progress`, when it is recorded ([below](#jobreport-progress)) | `progress` replaced whole, `heardAt` | nothing |
| `running` | `running` | `job:checkpoint` | `completedUnits` and `unitCursors` merged, `heardAt` | nothing |
| `running` | `running` | `job:cancel-requested`, the first | `cancelRequested` | `job:cancel-accepted` |
| `running` | `complete` | `job:settle`, `completed` | `completedAt`, `result`, `made` | `job:completed` |
| `running` | `pending` | `job:settle`, `failed`, when [a retry is allowed](#retries) | `retryCount + 1`, the checkpoint merged, `lastAttempt`; what the attempt had is dropped | `job:failed`, `willRetry` `true` |
| `running` | `failed` | `job:settle`, `failed`, when none is | `completedAt`, `error`, its class, the checkpoint merged, `made` | `job:failed`, `willRetry` `false` |
| `running` | `pending` | `job:settle`, `released` | the checkpoint merged, `lastAttempt`; what the attempt had is dropped, and no retry is spent | `job:released` |
| `running` | `cancelled` | `job:settle`, `released`, once a stop is asked for | `completedAt`, the checkpoint merged, `made` | `job:cancelled` |
| `running` | `failed` | `job:settle`, `released`, once the job's resource is made and no stop is asked for ([below](#jobsettle)) | as when none is allowed, with the dispatcher's `error` | `job:failed`, `willRetry` `false` |
| `pending` | `cancelled` | `job:cancel-requested` | `completedAt`, `cancelRequested` | `job:cancelled` |
| `pending` | `failed` | a take or a claim, when the Archivist does not hold the job's resource | `completedAt`, the Archivist's words as the `error` | nothing: there is no log |
| `complete`, `failed`, `cancelled` | removed | retention ([below](#periodic-work)) | the record is deleted | nothing |
| unknown: the record does not decode | removed | retention | the record is deleted | nothing |

**Terminal states are absorbing.** No trigger moves a job out of `complete`, `failed` or
`cancelled`; retention only deletes it.

**A change is announced when it is written.** The dispatcher tells every client how the job stands,
with [`job:announce`](#jobannounce), whoever made the change. A checkpoint is the one it
does not announce.

## Channels

The dispatcher answers twelve channels. Ten are registry **operations** (one request, one correlated
reply on the result or the failure channel); two are one-way and never replied to.

| Channel | Who may send it | Reply |
|---|---|---|
| `job:create` | anybody | `job:created` / `job:create-failed` |
| `job:ask` | a service | `job:ask-ok` / `job:ask-failed` |
| `job:take` | anybody | `job:take-ok` / `job:take-failed` |
| `job:claim` | anybody | `job:claimed` / `job:claim-failed` |
| `job:settle` | anybody; it counts from the attempt's holder | `job:settle-ok` / `job:settle-failed` |
| `job:cancel-requested` | anybody | `job:cancel-ok` / `job:cancel-failed` |
| `job:status-requested` | anybody | `job:status-result` / `job:status-failed` |
| `job:list-requested` | anybody | `job:list-result` / `job:list-failed` |
| `job:register-workers` | anybody | `job:register-workers-ok` / `job:register-workers-failed` |
| `job:workers-requested` | anybody | `job:workers-result` / `job:workers-failed` |
| `job:report-progress` | anybody; it counts from the attempt's holder | none |
| `job:checkpoint` | anybody; it counts from the attempt's holder | none |

What holds for all twelve:

- **They are taken one at a time,** in the order they arrive. A request that changes a job waits for the
  one before it to be answered, so none decides by what another is changing. The two reads a
  `job:create` makes do not hold up that line: it waits for them aside, and takes its turn once they are
  answered. No answer waits for the gateway to have taken the one before.
- **The gateway checks the payload first.** A payload that does not match the channel's schema is
  refused to its emitter with `400` and never reaches the dispatcher. The gateway replaces any
  `_userId` the emitter wrote with the verified principal's DID. A request with none is refused before anything
  else is looked at, with the refusal `without-user`: each of these but the two reads says who asks.
- **A frame that does not decode changes no job.** One that did not pass a gateway may not be its
  channel's payload: a field missing or of another type, or an id its kind refuses
  ([`ResourceId`](../definitions/schemas/components/schemas/resource_id.ml),
  [`JobId`](../definitions/schemas/components/schemas/job_id.ml),
  [`UserId`](../definitions/schemas/components/schemas/user_id.ml),
  [`AnnotationId`](../definitions/schemas/components/schemas/annotation_id.ml)), an empty one included.
  The dispatcher decodes a frame before it reads any of it, so such a frame is never acted on in
  part. For an operation the reply is the failure channel, with no code and the message
  `a <channel> that is not a <payload schema>: <what did not decode>`, before the queue is
  consulted. A one-way command is dropped: nothing is answered, and the dispatcher logs
  `A command that does not decode` with the channel and the reason.
- **All twelve are emitted globally,** never resource-scoped. A resource-scoped emit of any of them reaches
  only clients joined to that
  resource's scope for that channel, which the dispatcher never is, so the queue does not see it.
- **An operation request that no dispatcher hears is answered by the gateway,** on the operation's
  failure channel with `code: "peer-unavailable"` and the message
  `No subscriber for <channel>: the service that answers it is not connected`.
  A one-way frame that no dispatcher hears is lost.
- **A failure reply is a `CommandError`**: `message`, and `code` only where the sections below give
  one. The refusals the dispatcher makes itself are
  [`definitions/tables/dispatcher/messages.ml`](../definitions/tables/dispatcher/messages.ml)'s, word for
  word. Four of them carry a code, which a caller acts on: `none-pending`, `not-registered`, `not-found` and
  `peer-unavailable`.
- **A store that fails, or does not answer in time, refuses the request** with `code: "peer-unavailable"`
  and the store's message, or the refusal `no-answer-in-time`. Whoever asked asks again.

### `job:create`

Asks for a job. It is for whoever sends this. Reads `key`, `askedOf`, `job`, which is the job description,
and `_userId`
([`JobCreateCommand`](../definitions/schemas/components/schemas/job_create_command.ml)).

**An ask that is said twice is one job.** The job's id comes from who asks, the job's resource and the
`key`, which the asker's client makes for each ask
([`definitions/tables/jobs/id_cases.ml`](../definitions/tables/jobs/id_cases.ml)). So a client that has no
answer sends the same again, and nobody can ask under the id of somebody else's job. Where the queue has a job
of that id, in whatever state, nothing is created or changed, and the reply gives that job. Nothing compares
what the two ask for: a key said again with another ask on the same resource gives the first.

**`askedOf` names one principal who alone may take the job.** Without it anybody may. The queue does not ask
whether there is such a principal, or whether they take such jobs: it is for whoever asks to choose.

**A job description is its `jobType` and its params.** `jobType` is the verb that asks for the job:
`mark` annotates a resource, `yield` makes one, or makes the anchored text of one. What a `yield` job
makes is in its params, as `yields`.

| `jobType` | Its resource | `params` |
|---|---|---|
| `mark` | the description's `resourceId` | [`MarkJobParams`](../definitions/schemas/components/schemas/mark_job_params.ml): one of five schemas, told apart by `motivation` (`highlighting`, `commenting`, `assessing`, `linking`, `tagging`). Each motivation takes its own params and no others; [Mark](flows/MARK.md#delegation) lists them |
| `yield`, whose `yields` is `resource` | none of its own: the one its context focuses on | [`GenerationJobParams`](../definitions/schemas/components/schemas/generation_job_params.ml): what to make, and the gathered `context` to make it from. `title`, `storageUri` and `context` are required |
| `yield`, whose `yields` is `anchored-text` | the description's `resourceId`: the one whose text it is | [`AnchoredTextJobParams`](../definitions/schemas/components/schemas/anchored_text_job_params.ml): `mediaType`, the type of the resource's display, without its parameters and in lower case, which is required, and `replaces`, the checksum of the anchored text this one is to take the place of |

**A job for a text says of what type its file is,** so that it goes to a worker that reads that type.
Whoever asks for the job read the type from the resource's description. The dispatcher compares it with
nothing: it reads no resource. **It doesn't say which bytes.** The worker reads those the display has when it
begins, adds the text as theirs, and says in its result which they were. Where the display is given others
after that, the job goes on all the same ([WORKER-SERVICE.md](./WORKER-SERVICE.md#giving-a-resource-its-text)).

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
  derived, or with a param it does not take;
- a job that states a `rule`: only a [`job:ask`](#jobask) says that a rule asked;
- an ask with no `key`, or one that is not 1 to 64 letters, digits, `-` and `_`.

A param that a job for a resource does not take passes the gateway, because the schema of those params
is open. The dispatcher refuses it (check 4).

**Admission.** The checks run in this order; the first that fails is the reply,
`job:create-failed` with the refusal below, whose message
[`definitions/tables/dispatcher/messages.ml`](../definitions/tables/dispatcher/messages.ml) states word for word, as it
states every refusal the dispatcher makes itself. Only a refusal because a read failed carries a `code`
([The two reads](#jobcreate)).

| # | Applies to | Check | Refusal |
|---|---|---|---|
| 1 | all | `_userId` is present | `without-user` |
| 2 | `mark`, linking | every member of `params.entityTypes` is a registered entity type (**read 1**) | `entity-type-not-registered`, naming the unregistered members |
| 3 | `mark`, tagging | `params.schemaId` names a registered tag schema (**read 2**) | `tag-schema-not-registered` |
| 4 | `yield`, a resource | every param is one `GenerationJobParams` names | `yield-parameter`, naming the params it does not take |
| 5 | `yield`, a resource | when `params.entityTypes` is present and not empty: every member is a registered entity type (**read 1**) | `entity-type-not-registered` |
| 6 | all | a message can carry the job to its holder, with its `context` and with all it can gain by its end ([The job record](#the-job-record)). A message is the body of a `POST /bus/emit`, and carries at most its `x-xynolog-limits.maxBodyBytes` in the gateway's [API](../definitions/gateway/paths/emit_on_bus.ml) | `job-too-large` |
| 7 | all | the store accepts the new record | the store's error message, with `code: "peer-unavailable"` |

**The focus rule** derives the resource of a job that yields one from its gathered context,
`params.context.focus`: when `focus.kind` is `"resource"`, the resource is `focus.resource["@id"]`;
when it is `"annotation"`, it is `focus.sourceResource["@id"]`, the resource the focal annotation is
on. A focus of any other kind, or an `@id` that is not a
[`ResourceId`](../definitions/schemas/components/schemas/resource_id.ml), is not a
`JobCreateCommand`. For any other job the resource is the description's `resourceId`.

**The two reads** ask the Archivist over the bus, as the dispatcher's own requests:
`browse:entity-types-requested` (read 1) and `browse:tag-schemas-requested` (read 2), each with an
empty payload. They are made per `job:create`, only where the table says, after check 1, never
cached. No job needs both. Each waits up to 30 seconds. When a read fails, `job:create` is refused with the read's own message, and with
its `code` when the read's failure carried one. For an Archivist that is not connected, the read's
failure is the gateway's `peer-unavailable`
([`definitions/tables/gateway/messages.ml`](../definitions/tables/gateway/messages.ml)'s `failures`), and the refusal arrives
at once. A job that triggers
neither read is admitted without the Archivist.

**The record.** On admission the dispatcher builds the record — the id, `revision: 1`,
`retryCount: 0`, `maxRetries` by the kind of job, `created` now, `userId` the requester, `askedOf` where it was
given — and holds the job's params as they came, but for the `context`, which stands beside the job, and with what
it adds
([`JobParams`](../definitions/schemas/components/schemas/job_params.ml)):

- `resourceId`, the resource derived above;
- for a tagging job `schema`, the tag schema its `schemaId` names, so the worker needs no registry of
  its own;
- for a `yield` job whose context focuses on an annotation `annotationId`, that annotation's id
  (`focus.annotation.id`), so that everybody who is given the job knows which
  annotation it was asked for.

Nothing the caller sent is changed: `schemaId` stays beside `schema`.

**A job is done once, also when the queue has forgotten it.** The queue
[lets go](#periodic-work) of a job that ended, and an ask can be said again after that. The job then waits once
more, until somebody would take it. The record shows then that it had ended, and nobody is given it: the
queue stores it as it ended, and announces it.

**Reply.** `job:created` with `{ response: <the job> }`. It is stored before the reply is sent, and
announced independently of it.
*Held by `dispatcher/create`, `definitions/tables/jobs/id_cases.ml`.*

### `job:ask`

Admits a job that a rule asks for: the [Steward](STEWARD.md)'s command, which only a service may send.
Reads `jobId`, `requester`, `rule` and `job`
([`JobAskCommand`](../definitions/schemas/components/schemas/job_ask_command.ml)).

**It says of a job what a `job:create` leaves to the dispatcher.** `job` is the job description, as a
[`job:create`](#jobcreate) states it, and is admitted by the same checks. It is asked of nobody by name. Beside it:

- `jobId` is the id the job is to have. Its sender derives it from what is asked for
  ([The id of a job](STEWARD.md#the-id-of-a-job));
- `requester` is whom the job is for, and becomes its `metadata.userId`. The sender is recorded nowhere;
- `rule` becomes its `metadata.rule`.

**An ask that is said twice is one job,** as a `job:create` is.

**Reply:** `job:ask-ok` with `{ response: <the job> }`: the queue has it. Otherwise `job:ask-failed`,
with the refusal the same `job:create` would have. In all else the job is like any other: it is announced,
taken, tried again, cancelled and let go of as any. What tells it apart is [its turn](#in-what-order).
*Held by `dispatcher/ask`.*

### `job:take`

Takes one job, by its id, for whoever sends this. Reads `jobId`, `lastAttempt`, `instrument` and `_userId`
([`JobTakeCommand`](../definitions/schemas/components/schemas/job_take_command.ml)).

- **The sender says which attempt was the last to be over, as they saw the job:** its `lastAttempt.attempt`,
  and 0 where it has none. A job that waits is given only while that is so. So a copy of a take that comes
  after its sender gave the job back does not take it again.
- **A job that waits is theirs,** if it was asked of nobody by name or of them. It is given whether or not a
  claim would [pass it over](#what-a-claim-passes-over): a person may read what a worker cannot.
- **A job they hold is given to them again, whole,** also one that a worker of theirs claimed, and also once a
  stop is asked for.
- **Anything else is not theirs:** another holds it, it was asked of somebody else, or it has ended.

**Reply:** `job:take-ok` with `{ response: { accepted, job, context?, made? } }`
([`JobTakeReply`](../definitions/schemas/components/schemas/job_take_reply.ml)). `accepted` says whether they
hold it. If they do, what the job is to make a resource from stands beside it, and what was made for it so far.
If not, the job says why: who holds it, whom it was asked of, or how it ended. That somebody was sooner is no
error. A job the queue does not have is refused, `job:take-failed` with `code: "not-found"`.
*Held by `dispatcher/take`.*

### `job:claim`

Asks for the next job that one of the sender's workers takes. Reads `worker`, `instrument` and `_userId`
([`JobClaimCommand`](../definitions/schemas/components/schemas/job_claim_command.ml)).

1. **The worker is one the account has registered** ([`job:register-workers`](#jobregister-workers)). Any other
   is refused, with `code: "not-registered"`: so a claim that comes late, from a program that has gone, is
   given nothing.
2. **A worker that holds a job is given that one again.** So a claim whose answer was lost is made again.
3. **Otherwise it is given one job that waits,** that matches what the worker `accepts`, that was asked of
   nobody by name or of its account, and that the queue does not [pass over](#what-a-claim-passes-over): the
   first of them [in order](#in-what-order).
4. **That there is none is a decline, not an error:** `code: "none-pending"`.

**Reply:** `job:claimed` with `{ response: { job, context? } }`
([`JobClaimReply`](../definitions/schemas/components/schemas/job_claim_reply.ml)): the job, `running` in the
attempt it is given in, and beside it what it is to make a resource from. A job that is tried again carries the
checkpoint its earlier attempts left, which is how it is resumed.

**What a worker takes is a list of
[`JobFilter`](../definitions/schemas/components/schemas/job_filter.ml),** at least one. A filter is a
partial job description: `{ jobType: "mark", params: { motivation } }` for the `mark` jobs of one
motivation, `{ jobType: "yield", params: { yields: "resource" } }` for the jobs that yield a
resource, or `{ jobType: "yield", params: { yields: "anchored-text", mediaType } }` for the jobs
that yield the text of a file of one type. A job matches a filter when every field the filter states
equals the job's at the same path; what the filter leaves out is not compared.
[`definitions/tables/jobs/filter_cases.ml`](../definitions/tables/jobs/filter_cases.ml) is the table
every implementation answers alike. The gateway refuses a worker with no filter, a `mark` filter with
no motivation, a `yield` filter that does not say what is yielded, one for texts that names no type,
and a filter that states any other field.

**One job that cannot be recorded keeps nobody from the rest.** Where the Archivist cannot write an assignment,
the claim is refused with `peer-unavailable`, and the job goes on waiting. From then on claims pass it over while
a job that was asked for before that moment waits for them. Then it has its old place again, and of several such
the one that failed first is tried first. The dispatcher only remembers this: one that starts again tries each
in its old place once.
*Held by `dispatcher/claim`, `dispatcher/record`.*

#### What a claim passes over

**A `mark` job waits while its resource's text is being made.** The queue passes it over while the job for that
text that was asked for last is open: `pending`, or `running` in the hands of a worker, and not asked to stop. A
job for a resource's text is one that yields an `anchored-text` of the same `resourceId`, or the one that makes
that resource, where the file it makes is of a type whose text is
[derived](../definitions/schemas/components/schemas/derived_text_media_type.ml): a worker makes the text of
what it makes. That is all the queue knows of what one
kind of job is to another: a text comes before the annotations that are anchored in it. Whoever asks for the
annotations asks once, and whoever asked for the text may be anyone.

- **It goes by its own records,** at each claim. It reads nothing of the resource, writes nothing of the wait,
  and is the same after a restart. Whether the resource has a text is not its to know: a `mark` job that
  waits for no job is given out, and a worker that finds no text says so
  ([WORKER-SERVICE.md](WORKER-SERVICE.md#declines)).
- **Of several, only the one asked for last counts,** the last by `metadata.created`, and by id among equals.
  An earlier one can have read bytes the resource no longer has, or be held by a worker that is gone. The queue
  knows neither, but it knows which was asked for last. So where the resource has new bytes, or somebody asks
  again, what waits goes on as soon as that text is made. For this the queue
  [keeps](#periodic-work) that job once it has ended, for as long as an earlier one is `pending` or `running`.
  Somebody whose worker is gone for good asks for the text again, and what waits then waits for the new job.
- **A job that states a `replaces` is none of them,** and holds nothing back: the resource has a text while the
  next is made.
- **One that was asked to stop holds nothing back,** the record of which has a `cancelRequested`: whoever
  has it may never end it.
- **Nor does one that a person has:** one that is `running` and was taken by its id. They may need days for it, and
  whoever makes a resource by hand makes no text of it. **One that was asked of somebody by name is none of them,**
  as one that states a `replaces`: what was asked for before it holds the job back still.

**The job waits as any pending job does.** It is announced, listed and cancelled as one, and can be
[taken](#jobtake) by its id. When it is no longer passed over, it is [announced](#jobannounce) again, which wakes
workers for it at once: the job it waited for has ended, however it ended, was asked to stop, or was taken by
its id.

#### In what order

**What was asked of somebody by name comes first for them. Then what people asked for, as they asked for it. Then
what rules asked for, the newest first.**
Of the pending jobs a claim may be given and does not pass over, it takes:

1. of those asked of the claiming account by name, the one with the oldest `metadata.created`, and by id among
   equals;
2. where there is none, of those that have no `rule`, the same;
3. where there is none, of those that have one, the one with the newest `metadata.created`, and by id
   among equals.

A job that waits again keeps its `created`, and so its place. The order is by the records
alone, and not by what the broker delivered when, so a restart changes nothing of it.

**A text that another job waits for has that job's place,** where that is before its own: the place of the
first of them, if there are more. A job asked of somebody else by name counts for this as one asked of nobody.
Once none waits for the text, it stands where it stood.

**A job that waits changes when a text is made, and never whom it is for.** The job for the text keeps its
`requester` and its `rule`, and nothing records why its turn came when it did. Whoever asks for the text itself
has a job of their own for it, in their name.

[`definitions/tables/jobs/turn_cases.ml`](../definitions/tables/jobs/turn_cases.ml) has both, case by case:
which of the pending jobs may be given out, and in what order.
*Held by `dispatcher/waits`, `dispatcher/order`.*

### `job:settle`

Ends the attempt its sender holds. Reads `jobId`, `attempt`, `outcome`, `instrument`, what the outcome states,
and `_userId` ([`JobSettleCommand`](../definitions/schemas/components/schemas/job_settle_command.ml)).

| `outcome` | Says | Also states |
|---|---|---|
| `completed` | the work is done | `result`, what the holder has to say of it. A person need give none |
| `failed` | they could not do it | `error`; `failureClass`, where they know it; the checkpoint, where there is one |
| `released` | they let go of the job | the checkpoint, where there is one |

**The checkpoint is merged first** ([Checkpoints](#checkpoints)), whatever becomes of the attempt. A report of
[progress](#jobreport-progress) that was waiting for its turn is recorded with the end.

**`completed` is the holder's word.** The queue takes it, and the record says beside it what was made
(`made`). A result is one of its kind of job: a `mark` job's counts
([`MarkJobResult`](../definitions/schemas/components/schemas/mark_job_result.ml)), or how a `yield` job's
resource was written or what became of the text it was to add
([`YieldJobResult`](../definitions/schemas/components/schemas/yield_job_result.ml)), or a decline from any. One of
another kind is refused, `result-of-another`, and ends nothing. So is one that the job has no
[room](#the-job-record) for, `job-too-large`.

**`failed` is tried again where [a retry is allowed](#retries).** Then the job waits again, and has spent one.

**`released` gives the job back.** It waits for somebody again, and has spent no retry. There are two exceptions:

- **once a stop is asked for the job is cancelled,** whatever was made;
- **once its resource is made the job has failed,** with the error `given-back-once-made`: nobody else could make
  it again, or finish it.

**A job makes one resource, and then it is given to nobody again.** The dispatcher is told by the Archivist that
the resource is there, in the answer to what it appends, and tries no failure of such a job again.

**Reply:** `job:settle-ok` with `{ response: { accepted, job } }`
([`JobReply`](../definitions/schemas/components/schemas/job_reply.ml)). `accepted` says that the attempt is over as
its holder said: done, failed or let go. An end that is said again is `accepted` again. It is `false` where the
sender did not hold that attempt, or ended it another way, and nothing is changed: the job says how it stands.
The dispatcher knows whose the last attempt was that is over, and how it ended. Of one before that it knows only
that somebody failed or let go, since the job went on: either is `accepted`, whoever says it, and `completed` is
not. A job the queue does not have is refused, `job:settle-failed` with `code: "not-found"`.
*Held by `dispatcher/settle`, `dispatcher/again`.*

### `job:report-progress`

Says how far the holder of a job is. Reads `jobId`, `attempt`, `progress` and `_userId`
([`JobReportProgressCommand`](../definitions/schemas/components/schemas/job_report_progress_command.ml)). From
the attempt's holder, while it is open, the record's `progress` is replaced by it. From anybody else, or for
another attempt, it changes nothing. No reply: a report is announced when it is recorded
([`job:announce`](#jobannounce)).

**A report that comes too soon waits, and the latest one is kept.** One arriving within the
document's `progressWriteIntervalMs` of the last one recorded for that job takes the place of any that
waits already, and is recorded when the interval has passed, or with the attempt's end. So progress is
written no more often
than that, and the record still comes to hold the last its holder reported. No attempt's report is recorded
on the next. A dispatcher that stops loses the ones it holds.

**A report that the job has no [room](#the-job-record) for is not recorded,** on its own or with the attempt's
end. The job keeps the last that was. It takes the place of none that waits, and delays none that comes
after.
*Held by `dispatcher/progress`, `dispatcher/clocks`.*

### `job:checkpoint`

Records a job's finished units as they finish, so that an attempt that ends otherwise still leaves them. Reads
`jobId`, `attempt`, `completedUnits`, `unitCursors` and `_userId`
([`JobCheckpointCommand`](../definitions/schemas/components/schemas/job_checkpoint_command.ml)) and merges
them into the record ([Checkpoints](#checkpoints)), from the attempt's holder while it is open, and from
nobody else. Never throttled. No reply, and it is not
announced: nothing limits how often a worker sends one.

### `job:cancel-requested`

Asks for one job to be stopped, named by its id. Reads `jobId`, `instrument`
([`JobCancelRequest`](../definitions/schemas/components/schemas/job_cancel_request.ml)) and `_userId`. A
stop selects no other way: a request that names no job is not a `JobCancelRequest`, and the
gateway refuses it at its door.

| The job named | Effect | `accepted` |
|---|---|---|
| `pending` | cancelled now, `cancelRequested` naming who asks | `true` |
| `running` | `cancelRequested` names who asks, and its holder is to let go of it ([Cancellation](#cancellation)) | `true` |
| `running`, and a stop is asked for already | none: it names who asked first | `true` |
| `cancelled` | none | `true` |
| `complete` or `failed` | none | `false` |

**Reply:** `job:cancel-ok` with `{ response: { accepted, job } }`
([`JobReply`](../definitions/schemas/components/schemas/job_reply.ml)): whether a stop is asked for or the job is
cancelled, which for a running one does not say that it has stopped. A
job the queue does not have is refused, `job:cancel-failed` with `code: "not-found"`.
*Held by `dispatcher/cancel`, `sdk/wire/job-cancel-outcomes`.*

### `job:register-workers`

An account says which workers it runs. Reads `client`, `number`, `workers` and `_userId`
([`JobRegisterWorkersCommand`](../definitions/schemas/components/schemas/job_register_workers_command.ml)). A
**worker** is one thing of an account's that claims: its `id`, what it `accepts`, and the engine it works with and
that engine's limits, where it has one ([`JobWorker`](../definitions/schemas/components/schemas/job_worker.ml)).

- **It is the whole list, and takes the place of the last.** A worker listed without an `id` takes no job now,
  as when its program has stopped; what it `accepts` is what it takes when it does. An empty list says that the
  account runs none any more.
- **`client` and `number` tell a copy that comes late.** A client makes an id for itself when it begins, and counts
  what it says. One with a lower number than the last from that client changes nothing.
- **It is answered with what the account's workers hold,** `held`: the `jobId`, the `worker` and the `attempt` of
  each job that one of them claimed, whichever list it claimed under. A job the account took by its id is not
  among them. So a program that starts is told what its last run left, and ends it, and one that stops is told
  what it has to give back ([WORKER-CONTRACT.md](WORKER-CONTRACT.md#saying-who-works-here)).

**The list says what an account takes, and not that it is there.** The queue keeps it until the account says
another, and nothing about a job goes by its age.

**Reply:** `job:register-workers-ok` with `{ response: { held } }`.
*Held by `dispatcher/workers`.*

### `job:workers-requested`

Asks who takes jobs here. The payload is empty.

**Reply:** `job:workers-result` with `{ response: { accounts } }`
([`JobWorkersResult`](../definitions/schemas/components/schemas/job_workers_result.ml)): each account that has
registered a worker, what it said last, and when. It is how an app shows what can be asked for, by which
engine, and of whom. A person who takes jobs by their id is in it only if they registered.
*Held by `dispatcher/workers`.*

### `job:status-requested`

Reads one job. Reads `jobId`
([`JobStatusRequest`](../definitions/schemas/components/schemas/job_status_request.ml)).

- No record, or one of a job the queue [keeps no longer](#periodic-work): `job:status-failed`, the
  refusal `job-not-found`, with `code: "not-found"`.
- Otherwise `job:status-result` with `{ response: <the job> }`
  ([`JobStatusResult`](../definitions/schemas/components/schemas/job_status_result.ml)).

A job that has ended is readable for as long as the queue keeps it, a day ([Periodic work](#periodic-work)).
*Held by `dispatcher/status`.*

#### Following a job

A follower gives its caller the job, each time it learns of a change of it. The first is what the queue
answered its `job:create` with, and it gives nothing before that, a copy that reached the client ahead of the
reply among it. The job names itself, so its caller has the id from then on: for `job:cancel-requested`, for
`job:status-requested`, and to say it to others.
*Held by `sdk/live/job-created`.*

**A follower is told how its job goes, and never asks because time has passed.** It reads one channel,
[`job:announce`](#jobannounce), and gives each copy of its job that is later than the last it gave, by
`metadata.revision`, and none that is not. What there is to say of a job is all in it: who took it
(`holder`, `attempt`), how far they are (`progress`), that an attempt is over and why (`lastAttempt`), that a stop
is asked for (`cancelRequested`), and how it ended. So a caller who missed one copy has missed nothing that the
next does not say, but for a step of the progress.
*Held by `sdk/live/job-announced`, `sdk/live/job-given-back`, `sdk/live/job-asked-to-stop`,
`definitions/tables/client/state_units.ml`.*

**It ends with its job.** `complete` is given, and the follower is done. A job that ended as `failed` is given, and
then the follower fails as `job.failed`, with the job's `error`; one that was `cancelled` is given, and then it
fails as `job.cancelled` ([`definitions/tables/errors/codes.ml`](../definitions/tables/errors/codes.ml), `job`). An
attempt that failed and is to be tried again is no end: the job is `pending` again, and says why in `lastAttempt`.
*Held by `sdk/live/job-failed`, `sdk/live/job-cancelled`, `sdk/live/generation-retried`.*

An announcement is a passing frame: a stream that is down when one is published does not carry it later, and
nothing redelivers it ([TRANSPORT-CONTRACT.md](./TRANSPORT-CONTRACT.md#delivery)). So a follower asks
for the job's status (`job:status-requested`) when it may have missed something, and at no other time:

- its stream opened again after a drop;
- it refused an announcement, which may have been this job's;
- its reader fell behind and lost frames, in an SDK whose readers can;
- the queue let go of its job, which an announcement with no `job` says. The status says so too, and
  ends the follower.

A follower that begins while its stream is not open asks nothing when it opens: `job:create` waits for
that opening ([TRANSPORT-CONTRACT.md](./TRANSPORT-CONTRACT.md#requests)), so nothing was said of the job
before it.

It has one ask unanswered at a time. Whatever has it ask meanwhile has it ask once more when that one is
answered or has failed, and what has it ask before the job has its id has it ask once the job does.
*Held by `sdk/live/job-across-drop`, `sdk/live/job-failed-unheard`, `sdk/live/job-cancelled-unheard`,
`sdk/live/job-refused-announcement`, `sdk/live/job-let-go`,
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

**A follower gives up on no job by itself,** and asks for none to be stopped, however long nothing is announced of
it. Whoever has the job may be a person, who may need days for it, and one that waits may wait as long for somebody
to take it. A client says since when instead: since when a job waits (`created`), and when its holder was last
heard of (`heardAt`). Somebody who would rather not wait asks for the job to be [stopped](#cancellation).
*Held by `definitions/tables/client/state_units.ml`.*

#### Following every job

A client that shows what a knowledge base's jobs are doing holds them all as one value, a
[`JobsState`](../definitions/schemas/client/types/jobs_state.ml): every job the queue has, whoever
asked for it, the open ones and each that ended, for as long as the queue
[keeps it](#periodic-work). It is what the `jobs` unit of
[`definitions/tables/client/surface.ml`](../definitions/tables/client/surface.ml) gives, for the
knowledge base or for one resource. It rests on the queue's word alone,
[`job:list-requested`](#joblist-requested) and [`job:announce`](#jobannounce).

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

- A page that cannot be sent: `job:list-failed`, the refusal `list-not-sent`, no code, once the
  transport gives up.
- Otherwise `job:list-result` with `{ response }`
  ([`JobListResult`](../definitions/schemas/components/schemas/job_list_result.ml)): `jobs`, the page;
  `total`, how many jobs the queue has; the `limit` asked for; and `next`, where the page after this one
  begins.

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
`limit`, and only one with no `next` is the last.

A client that keeps a list of jobs opens its stream first and lists second
([Following every job](#following-every-job)).
*Held by `dispatcher/status`, `dispatcher/clocks`.*

## What the dispatcher emits on its own

### `job:announce`

How a job stands, told to everyone as it changes. Payload
([`JobAnnouncement`](../definitions/schemas/components/schemas/job_announcement.ml)): `jobId`, and
`job`, the job as every answer gives it. One with no `job` says that
the queue has let go of it: a status answers `job-not-found` from then on. Registry kind `event`, audience
`everyone`: a client that follows one job filters
by its id, and a resource's viewers by its `params.resourceId`.

It is emitted:

- **when a change of the job is written** ([The state machine](#the-state-machine)). A checkpoint is not
  announced;
- **when a job that waits may be claimed that was [passed over](#what-a-claim-passes-over)** until now;
- **when a request finds the job waiting,** and asks for what is so already
  ([What is asked for twice](#what-is-asked-for-twice-is-so-once));
- **when the queue lets go of the job,** by [retention](#periodic-work), and when a take, an end or a stop
  names a job it does not have. So whoever followed a job that was lost with its queue hears of it;
- **when the store delivers the dispatcher a job it has not announced as the job stands**
  ([Storage](#storage)). So a dispatcher that starts tells again of every job that has not ended, and
  of each whose end the one before it wrote and did not announce.

**It is also what wakes a worker.** A worker claims when it becomes idle, and once nothing waits for it, it
hears here of the next job it takes ([WORKER-CONTRACT.md](WORKER-CONTRACT.md#claiming)). An announcement reserves
nothing: the job a worker is given may be another than the one it was woken by.

**It carries the job as it stands when it is sent,** not what changed. So a job may be announced again
with nothing changed, and two changes that come close together may be announced as one, the later. Two
that carry the job are not ordered: `metadata.revision` says which is the later
([The job record](#the-job-record)).

**That the queue has let go of a job is the last said of it.** It has no revision to be known as the later
by, so the dispatcher sends it only once every other announcement of that job is answered. One that came
after it would give the job back to a client, and nothing would say again that it is gone.

**Each change is announced at least once.** An announcement the gateway
does not take is sent again, with the job as it stands by then, when the dispatcher next extends its
leases, and the lease of a job that has ended is kept until its end is announced, or its letting go. A
letting go is sent again at the next retention pass.

A client whose stream is down when a job is announced is not told later. How it learns what it missed
is in [Following a job](#following-a-job) and [Following every job](#following-every-job).
*Held by `dispatcher/announce`, `dispatcher/clocks`, `dispatcher/restart`.*

## Periodic work

The interval below is the document's `timing`; the value shown is the one the launcher writes.

| Work | Every | What it does |
|---|---|---|
| Retention | 1 h | lets go of each job whose `completedAt` is more than 24 hours in the past, but for [some for a text](#periodic-work), and of each record that does not decode whose last write is: announces it, then deletes the record |

A pass that is still running when the next one is due is skipped.

**There is no other.** No worker is woken because time has passed, and no job is taken from its holder because
it has.

**Retention.** The queue keeps a job for 24 hours once it has ended. After that no list gives the job
and its status is `job-not-found`, whether or not its record is still there. The next pass announces
that the queue has let go of it ([`job:announce`](#jobannounce)), and deletes the record once the gateway
has taken the announcement. So a dispatcher that stops between the two announces it again, and nobody
who hears it can list the job afterwards. A pass sends one announcement at a time, and ends at the first
the gateway does not take: what is left is the next pass's. A terminal record whose `completedAt` does
not parse as a time is one the queue keeps no longer.

**A job for a text is kept past the day while one for the same resource that was asked for before it is
`pending` or `running`,** and is listed as ever. By it the queue knows that the earlier one is
[waited for by none](#what-a-claim-passes-over).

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
It has two parts, merged differently ([`checkpoint.rs`](https://github.com/xynolog/images/tree/main/packages/rust/dispatcher-handlers/src/checkpoint.rs)):

- **`completedUnits` is a set, merged by union.** A unit is an entity type for a linking job, a
  category for a tagging job, and the job's own motivation for every other `mark` job. A unit
  once recorded stays recorded. What a checkpoint states of anything else, here or in `unitCursors`, is
  passed over. `completedUnits` is what says a unit is finished: a cursor never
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
  ([WORKER-CONTRACT L2](./WORKER-CONTRACT.md#the-attempt)): where the unit ended, `next` at the
  length of the text and `size` the size its last piece was cut at, with its final `found`,
  `emitted` and `errors`. A later attempt skips the unit and counts it by that cursor. The
  dispatcher reads nothing of a cursor but its `next`, and does not hold a finished unit to having
  one: a unit named finished with no cursor stated is recorded as finished, with none.
  `unitCursors` is absent from a record no checkpoint has stated a cursor for.

The same merge applies to `job:checkpoint` and to the checkpoint a `job:settle` states, however the attempt
ends.

## Cancellation

**A job that waits is cancelled by the dispatcher**, on a `job:cancel-requested` that names it.

**A job that somebody holds is stopped by them.** The dispatcher records and announces that a stop is asked for,
and by whom; the job goes on `running`. Its holder hears of it from the job, and lets go of it:
`released`, and it is cancelled, with whatever was made for it counted. One who is done by the time they hear of
it says `completed`, and the job is `complete`. After a stop nothing is tried again: a `failed` ends the job too.
The first-party worker stops at the job's next stopping
place and not at once: it does not interrupt a generation that is under way
([WORKER-SERVICE.md § Cancellation](./WORKER-SERVICE.md#cancellation)).

**A stop stays asked for** as long as the job is held, and nobody is given the job after it.

**What a cancelled job says:** who asked for the stop, and, where somebody held it then, who that was. One that was asked
of somebody by name and that they themselves cancelled while it waited was turned down.

## Retries

When an attempt ends as `failed`, the job is tried again exactly when

```text
failureClass is neither "deterministic" nor "withheld"  and  retryCount < maxRetries
  and  no stop is asked for  and  the job's resource is not made
```

evaluated on the record before the failure is applied. `failureClass` is the holder's claim about
the failure ([`FailureClass`](../definitions/schemas/components/schemas/failure_class.ml)), one of three:

| `failureClass` | The claim | Tried again |
|---|---|---|
| `transient` | nothing about the request was judged: a bound ran out, a provider said not now | while budget is left |
| `deterministic` | the same request cannot succeed a second time | never |
| `withheld` | the model's provider had the request and withheld its answer, by a refusal or a content filter, and withholds the same request again | never |

An absent `failureClass` is a failure nobody classified, and counts as `transient`. A `withheld`
failure is told from a `deterministic` one so that whoever reads the failure can tell "the provider
would not answer" from "the job broke" without reading the error's text. The class is stated on the
`job:settle`, on the `job:failed` event the Archivist records
([ARCHIVIST.md](ARCHIVIST.md#a-job)), and on the job, in its `lastAttempt` or, once it has failed for good, beside its
`error`.

**The dispatcher alone decides it,** and its answer to the `job:settle` shows it, by the job. It answers
[`definitions/tables/jobs/retry_cases.ml`](../definitions/tables/jobs/retry_cases.ml). With the budgets
set at admission every job is tried again at most once. One that yields a resource asks its model a second time.

A job that is tried again is `pending`, with `retryCount` one higher, its checkpoint merged, and the attempt that
failed as its `lastAttempt`. It is announced at once, with no delay, so workers are woken for it. One that is
given back spends no retry, and nothing limits how often that happens.

## Storage

The queue lives in the messaging broker's JetStream: **a KV bucket** holding one authoritative
record per job, **a second** holding what each account said last of its workers, and **a stream** whose messages
deliver jobs to the dispatcher. Every transition is a
**compare-and-swap** on the revision the broker gives the key, which is not the `metadata.revision`
the record holds: the dispatcher reads the record, checks the state the
transition needs, and writes only if nobody wrote in between; on a conflict it reads again, up to 20
times, and then fails the operation with `Job <jobId> transition failed after 20 CAS attempts`.
Admission is the one write that is not a compare-and-swap: it creates the record, failing if the id
exists, and then publishes the job's message, on the subject of its type. The dispatcher creates the buckets, the stream and
the consumer where they are missing, and at each start changes a consumer that is not as it would have made
it. The exact layout — bucket, stream, subjects, consumer
and record encoding — is specified machine-readably in [`definitions/tables/jobs/storage.ml`](../definitions/tables/jobs/storage.ml).

**A stored record that does not decode** — not a
[`JobRecord`](../definitions/schemas/components/schemas/job_record.ml), an id its kind refuses included —
fails an operation that names its job, with `job <jobId>'s record: <why>`. A pass over every record
goes on past it: a claim's search, what an account's workers hold,
retention, the list and the queue's counts each log `A stored job record that does not decode` with its id and reason, and
take the next. Such a record is never given out, cancelled, listed or counted, and is reported at
every pass until [retention](#periodic-work) deletes it.

**A delivered message is the dispatcher's lease on the job.** The dispatcher holds each delivered
message, extends every lease every 7.5 seconds, and settles a lease when the job has ended and its end
has been announced: acknowledged on `complete`, terminated on `failed` or `cancelled`. A job that waits again
keeps its lease. **The broker holds none back for want of an acknowledgement,** as the consumer's
`maxAckPending` says, so any number of jobs may wait, and a new one is delivered however many do. A
delivery for a job with no record is terminated. Any other has the job announced, unless
this dispatcher has announced it as it stands ([`job:announce`](#jobannounce)). One for a job that has not
ended is held, and one for a
terminal job is acknowledged, its end once announced. If the dispatcher stops, it settles nothing,
and after 30 seconds without an extension the broker redelivers its messages to the next dispatcher.

**A queue that is lost with its broker is not rebuilt from the record.** Whoever held a job ends it as ever, is told
that there is no such job, and stops; who follows one hears that the queue has let go of it. The list of who works
here is empty until each has registered again, which a worker does when a claim is refused for it. What waited is
asked for again by whoever wants it. The log keeps an attempt that nobody ended.

## Health

The dispatcher answers `GET /health` on the document's `port` (24105 as deployed) with `200`,
`Content-Type: application/json` and `{"status":"ok","queue":"jetstream"}`
([`DispatcherHealth`](../definitions/schemas/dispatcher/dispatcher_health.ml)). The path is matched
without its query string: `GET /health?probe=1` is answered as `GET /health` is. A request of any
other path, and a request of `/health` by any other method, is answered `404` with no body.
*Held by `dispatcher/boot`.*

It begins answering only after its boot has done everything else, in this order: authenticate as its
service account, connect the queue (within `timing.bootDeadlineMs`, 60 seconds as deployed, or exit
with status 1 so its supervisor restarts it), register the twelve handlers, and attach its bus
connection's inbound and outbound paths. A `200` therefore means the queue connected and the
handlers are attached; it does not wait for the SSE subscription to open. The body does not change
while the process runs.

## Known defects

Behaviour that is a defect. Each is described as it happens; none is a rule of the
protocol.

- **Admission writes the record, then publishes.** When the publish fails, the reply is
  `job:create-failed` while a `pending` job exists that can be claimed; having no message, it has no lease, and an
  announcement of it that the gateway does not take is not sent again.
- **The stream and the buckets are created if missing but never updated.** A changed setting of any
  takes effect only on a fresh broker.
- **`/health` is static.** It never reports a lost broker connection, while the launcher reads
  `queue` as live. The launcher waits 30 seconds for it; the
  dispatcher allows itself 60 seconds to connect the queue.
- **A status does not tell a job that was from one that never was.** After 24 hours a finished job
  answers `job-not-found`, as an id that never existed does.
- **Nothing enforces one dispatcher.** A second dispatcher on the same knowledge base answers every request a second
  time. Only the deployment prevents it.
