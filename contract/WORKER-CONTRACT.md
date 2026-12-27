# Worker Contract

What a worker promises the dispatcher and everyone who follows a job. A
**worker** is any party that takes jobs and says how each one went: the
Worker service, or one written on an SDK by somebody else, in any language.
What the dispatcher does with a worker's messages is [JOBS.md](./JOBS.md).
How to write a worker is the
[`xynolog-worker` skill](https://github.com/xynolog/docs/blob/main/builder/skills/xynolog-worker/SKILL.md).

If the code deviates from what is written here, the code is wrong, or this
document is wrong and is corrected deliberately. There is no third option.

**How this document is held.** Each rule ends with *Held by* and what fails
when a worker breaks it: a case of the worker conformance suite
([`conformance/worker`](../conformance/worker/README.md),
which every SDK with a worker's surface runs), a file of the dispatcher suite
([`conformance/ocaml/dispatcher`](../conformance/ocaml/dispatcher/README.md)),
or another test in the repository. A rule marked "Held by no case" is one
nothing checks. Nothing checks the names themselves: that something named
here exists, or that each case of the worker suite is named by a rule.

## What a worker is

A worker signs in as an agent, an account whose token carries the
`xynolog-worker` role and no other
([RBAC.md § A worker is no service](./RBAC.md#a-worker-is-no-service)); the
dispatcher refuses a claim from anyone who does not carry it
([JOBS.md § `job:claim`](./JOBS.md#jobclaim)). What it is called is the `name`
in its token, which is its issuer's to give
([EVENT-BUS.md § Identity](./EVENT-BUS.md#identity-_userid-and-_roles-are-gateway-stamped)).
It holds one job at a time. A process that runs several jobs at once runs
several workers, and they may share one sign-in and one stream: the Worker
service is one agent, with a worker for each engine it runs
([WORKER-SERVICE.md § The agent](./WORKER-SERVICE.md#the-agent)).

A worker does three things, and this document is about those three: it
**claims** a job, it reports the job's **lifecycle**, and it stays
**live** while it holds one. The work itself (reading a resource, calling a
model, deciding what to annotate) is the worker's own and is not specified
here, except for one thing every worker that commits annotations must do
([Committing annotations](#committing-annotations)), and for the trace a
worker that exports telemetry runs a job in ([Traces](#traces)).

## The stream

- **S1.** A worker's stream names the reply channels of the operations it
  awaits, and the channels its claims read: the `names` of
  [`definitions/tables/client/surface.ml`](../definitions/tables/client/surface.ml)'s
  `jobClaimChannels`, and of `jobCommitChannels` for a worker that commits.
  It names no channel it does not read.
  *Held by `worker/claim-on-start`.*

## Claiming

A claim is `job:claim` with `accepts`: one or more filters, each a partial
job description. The dispatcher answers with the next pending job that
matches one of them, or with `none-pending`.

- **C1.** A worker claims when it becomes idle, and at no other time. It
  becomes idle when it starts and its stream is open, when it settles a job,
  when a `job:queued` that matches its claim arrives while it holds nothing,
  and when its stream opens again after a drop.
  *Held by `worker/claim-on-start`, `worker/lifecycle`, `worker/claim-on-announcement`, `worker/claim-on-reopen`.*
- **C2.** One claim is in flight at a time.
  *Held by `worker/one-claim-in-flight`.*
- **C3.** A `job:queued` that arrives while a claim is in flight earns
  exactly one more claim, made when the first is answered with no job.
  *Held by `worker/one-claim-in-flight`.*
- **C4.** A `job:queued` that arrives while a job is held is ignored. The
  settle claims.
  *Held by `worker/announcement-while-held`.*
- **C5.** A `job:queued` that matches none of the worker's filters causes
  no claim. The worker compares an announcement with its filters as the
  dispatcher compares a job with a claim, and
  [`definitions/tables/jobs/filter_cases.ml`](../definitions/tables/jobs/filter_cases.ml) is the table
  both answer alike.
  *Held by `worker/claim-on-announcement`, `sdk/typescript/core/src/__tests__/job-filter.test.ts`.*
- **C6.** `none-pending` is not a fault. The worker waits for its next idle
  moment and reports the answer to nobody.
  *Held by `worker/none-pending`.*
- **C7.** Any other refusal is reported with its code, and the worker waits
  for its next idle moment. `unauthorized` is reported as such: a credential
  that cannot claim will not be able to later.
  *Held by `worker/refusal`.*
- **C8.** A stream that hands over to a new connection without closing has
  not opened again, and causes no claim.
  *Held by `worker/handover`.*
- **C9.** A reply to a claim that names no job id, no job type or no
  parameters is refused where it arrives, reported as a refusal, and never
  run. The worker goes on claiming. A reply that names all three, whose
  parameters are not its job type's, names a job to settle:
  [R3](#the-claimed-record).
  *Held by `worker/malformed-reply`.*
- **C10.** A claim waits `jobClaimTimeoutMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)) for its answer. One
  not answered by then is reported as a refusal.
  *Held by `worker/claim-timeout`.*
- **C11.** A `job:queued` the worker's transport refused
  ([`definitions/tables/bus/frame_cases.ml`](../definitions/tables/bus/frame_cases.ml)) was received
  all the same. No filter can be compared with what cannot be read, so it
  counts as one that matches: it causes a claim while the worker holds
  nothing, earns one more while a claim is in flight, and is ignored while a
  job is held, and the queue answers the claim as it answers any.
  *Held by `worker/claim-on-refused-announcement`.*

## The claimed record

- **R1.** The job's id, its type, its parameters and its retry budget are
  the claimed record's: `metadata.id`, `metadata.type`, `params`,
  `metadata.retryCount` and `metadata.maxRetries`.
  *Held by `worker/claim-on-start`.*
- **R2.** `metadata.completedUnits` and `metadata.unitCursors` are the
  checkpoint earlier attempts left, and a worker resumes from them: a
  finished unit is not done again, and an unfinished one continues from its
  cursor. `completedUnits` is what says a unit is finished, and a cursor
  never says so: `unitCursors` holds the furthest each unit begun got, with
  what it had counted there, and a finished unit's is where it ended. So a
  worker that does not do a finished unit again can still count it, by that
  cursor. Absent, each reads as none; a finished unit the record holds no
  cursor for is not done again, and nothing says what it counted. A worker
  reads them as the dispatcher states them and repairs nothing; what the
  dispatcher keeps of a checkpoint is
  [JOBS.md § Checkpoints](./JOBS.md#checkpoints).
  *Held by `worker/checkpoint-read`, `dispatcher/progress`.*
- **R3.** A claimed job whose `params` are not its job type's is never run:
  [`MarkJobParams`](../definitions/schemas/components/schemas/mark_job_params.ml)
  for `mark`,
  [`YieldJobParams`](../definitions/schemas/components/schemas/yield_job_params.ml)
  for `yield`, with what the dispatcher adds read as
  [`JobParams`](../definitions/schemas/components/schemas/job_params.ml) states it
  (`resourceId`, and a tagging job's `schema`). The worker hands it to no
  one and emits no `job:start`. It settles the job at once with `job:fail`
  ([L3](#the-lifecycle)): `failureClass` `deterministic`, no checkpoint,
  `willRetry` as [L4](#the-lifecycle) states it, and as its `error` "the
  params of a `<jobType>` job are not `<schema>`'s: " and then the first
  fault, by its way within the params, in the words every SDK says one in
  ([`definitions/tables/client/fault_words.ml`](../definitions/tables/client/fault_words.ml),
  [TRANSPORT-CONTRACT.md](./TRANSPORT-CONTRACT.md),
  definitions/tables/client/surface.ml's `faultOf`). Parameters that are wrong are wrong at
  every attempt. A refusal, as [C9](#claiming)'s, would leave the job
  running until the dispatcher's sweep failed it as held by a worker
  presumed dead, which is retried; failing it settles it once and records
  why. The worker then goes on claiming. Such a job reaches a worker only
  around the gateway's and the dispatcher's checks of a `job:create`
  ([JOBS.md § `job:create`](./JOBS.md#jobcreate)). A job the worker does
  hand out gives its params as it read them, that schema and without what
  the dispatcher adds: the held job's `description`
  ([definitions/tables/client/surface.ml](../definitions/tables/client/surface.ml)'s `heldJob`).
  Whoever holds it reads them there, and does not read `params` again.
  *Held by `worker/malformed-params`, `worker/claim-on-start`,
  `worker/lifecycle`, `worker/anchored-job`, `worker/text-job`.*

## The lifecycle

- **L1.** `job:start` is emitted once, after the claim and before any other
  lifecycle message, with `resourceId`, `jobId`, `jobType` and `attempt`, what
  the job `yields` when it is a `yield` job, and `annotationId` when the job is
  anchored to one: a `yield` job whose context is focused on an annotation.
  Every lifecycle message the job sends after it names that annotation too: its
  progress, the progress record it carries, and its settling.
  *Held by `worker/lifecycle`, `worker/anchored-job`, `worker/text-job`.*
- **L2.** While it works a worker may emit `job:report-progress` and
  `job:checkpoint`, any number of each. A progress report carries what
  `job:start` carried, but for `yields` and its `instrument`
  ([L9](#the-lifecycle)). A checkpoint carries `jobId`, the units finished,
  and a cursor for each unit begun. A checkpoint that names a unit finished
  carries that unit's cursor, where it ended: the dispatcher keeps it
  ([JOBS.md § Checkpoints](./JOBS.md#checkpoints)), and it is what a later
  attempt counts the unit by. Each one emitted counts as activity
  ([Liveness](#liveness)).
  *Held by `worker/lifecycle`, `worker/stall`, `worker/anchored-job`, `worker/text-job`.*
- **L3.** A worker settles each job it claimed exactly once, with one of
  `job:complete`, `job:fail` or `job:cancel`.
  *Held by `worker/lifecycle`.*
- **L4.** `job:fail` carries the error; the failure's class, when the worker
  knows it (`transient`, `deterministic` or `withheld`:
  [JOBS.md § Retries](./JOBS.md#retries)); the checkpoint, when there is
  one, as a `job:checkpoint` states one ([L2](#the-lifecycle)); and
  `willRetry`, which is what
  [`definitions/tables/jobs/retry_cases.ml`](../definitions/tables/jobs/retry_cases.ml) answers for
  the claimed record's retry budget and that class. The dispatcher applies
  the same table, so a follower told `willRetry` is told what the queue
  will do.
  *Held by `worker/fail-will-retry`, `worker/fail-final`.*
- **L5.** Every lifecycle message is emitted globally. None carries a scope.
  *Held by `worker/lifecycle`.*
- **L6.** After it settles, a worker is idle ([C1](#claiming)).
  *Held by `worker/lifecycle`.*
- **L7.** `job:complete` states the job's `jobType` and a result that is that
  verb's: a `mark` job's counts or a decline; a `yield` job's resource, what
  became of the anchored text it was to add, or a decline. The gateway refuses
  any other, and the record passes over a completion of another verb than the
  job's, or of another thing than the job yields.
  *Held by `worker/lifecycle`, `worker/text-job`, `dispatcher/conclude`, `archivist/jobs`, the compiler's `Jobs_rules`.*
- **L8.** A worker that stops while it holds a job fails the job first:
  `job:fail`, with an error saying that the worker stopped, no failure class,
  and `willRetry` as [L4](#the-lifecycle) states it. The queue then retries
  the job at once, if its budget allows. A worker that is killed, or dies,
  says nothing: the job stays `running` until the dispatcher's sweep of
  running jobs concludes it ([JOBS.md § Periodic work](./JOBS.md#periodic-work)).
  *Held by `worker/stop-while-held`.*
- **L9.** What a worker did a job with it says itself, as an `instrument`
  ([ARCHIVIST.md § What it was done
  with](./ARCHIVIST.md#what-it-was-done-with)): on `job:start`, on each
  `mark:commit`, on the upload of what a `yield` job made, a resource or a
  text, and on the `job:complete` or `job:fail` that settles the job. Each
  carries what the worker's code gave that call, and nothing where it gave
  none: a held job keeps none from one call for the next. So the `job:fail`
  an SDK sends of itself ([R3](#the-claimed-record), [L8](#the-lifecycle))
  carries none. No other lifecycle message takes one.
  *Held by `worker/lifecycle`, `worker/commit-acknowledged`, `worker/fail-will-retry`, `worker/malformed-params`, `worker/stop-while-held`, and, for the upload, by `sdk/wire/content-upload` and `worker-service/yield`.*
- **L10.** A worker that settles a job, or stops while it holds one, while a
  commit of that job waits for the record
  ([A5](#committing-annotations)) does not wait with it. The commit ends: its
  request is abandoned
  ([TRANSPORT-CONTRACT § Requests](./TRANSPORT-CONTRACT.md#requests)), the
  batch is not sent again, and the commit fails as `bus.closed`, for a settle
  as for a stop. What was sent stays sent, so the record may yet hold the
  batch. A caller can abandon its commit as it can a request, in a wait
  between two sendings too: nothing more is sent, and nothing more is
  reported. A cancellation asked of the job ends no commit
  ([X1](#cancellation)).
  *Held by `worker/commit-stopped`, that a stop does not wait, by `worker/commit-cancel-requested`, for a cancellation, and by each SDK's own tests, for the rest.*

## Committing annotations

A worker that makes annotations commits them with `mark:commit`, a batch at
a time, for the job it holds. A held job commits for itself: an SDK's held job
has the call, and what follows is what that call does.

- **A1.** A commit by a worker cites the job it fulfils, in `jobId`. One
  that cites none is refused.
  *Held by `worker/commit-acknowledged`, `archivist/jobs`.*
- **A2.** A worker supplies the `id` of every annotation it commits. An
  annotation is recorded once, by its `id`: one whose `id` the resource
  already holds is not recorded again, and neither is one that somebody
  removed from it since the job was first assigned
  ([ARCHIVIST.md § Annotations](./ARCHIVIST.md#annotations)). So a worker
  derives each `id` from what the annotation is (its resource, its
  motivation, where it is anchored, its body) and from nothing about the
  attempt, and a job that is retried or resumed commits the same annotations
  under the same ids. An `id` made afresh on each attempt records every
  annotation again.
  *Held by `archivist/annotations`, `archivist/jobs`, `sdk/typescript/core/src/__tests__/annotation-of-span.test.ts`.*
- **A3.** An annotation committed with no `id` is not recorded.
  *Held by no case.*
- **A4.** A commit is established when the record acknowledges it
  (`mark:commit-ok`), and not before: the gateway taking the message says
  nothing of the record. A worker waits for the acknowledgement, as
  [A5](#committing-annotations) says, and counts nothing of the batch as done
  until it is established. A batch of no annotations is no commit: nothing is
  sent.
  *Held by `worker/commit-acknowledged`, `worker/commit-empty`.*
- **A5.** Only the record answers a commit. `mark:commit-ok` establishes it, and
  `mark:commit-failed` fails it at once, with the record's reason, unless its
  `code` is `peer-unavailable`: that is the gateway's word, that nobody who
  records annotations is connected. While the record has not answered, the
  worker sends the same batch again, each time as a request of its own, and
  asks nothing. It may: an annotation is recorded once, by its `id`
  ([A2](#committing-annotations)). The batch is the one the commit was called
  with, whatever its caller has done with its list since.
  - **What is sent again.** A sending that failed with one of the codes the
    `follow` rule names
    ([`definitions/tables/retry/rules.ml`](../definitions/tables/retry/rules.ml)),
    each time; and one that failed as `error`, as a reply that cannot be read
    fails a request, once in a commit. A second `error`, or any other code,
    fails the commit.
  - **When.** At once after a `bus.timeout`, and `markCommitAgainMs` after any
    other failure, counted from it.
  - **For how long.** A commit has twice `markCommitTimeoutMs`, from its call.
    Its first sending is always made. Each waits `markCommitTimeoutMs`, or
    what is left of the commit's time when that is less. The commit is over
    at its second `bus.timeout`, at the `bus.timeout` of a sending that was
    given less than `markCommitTimeoutMs`, and when the next sending would
    begin at the end of the commit's time or later. It then fails at once, as
    its last sending did.

  The batch of a commit that failed may be on the record all the same. An
  answer to one sending is no answer to another: one that comes after its own
  sending's time counts for nothing.
  *Held by `worker/commit-ack-lost`, `worker/commit-ack-unreadable`, `worker/commit-ack-unreadable-twice`, `worker/commit-never-acknowledged`, `worker/commit-peer-unavailable`, `worker/commit-given-up`, `worker/commit-refused`, `worker/commit-refused-at-last`, `worker/commit-forbidden`, `worker/commit-gateway-unavailable`, `worker/commit-time-spent`, and, for which codes the `follow` rule names, by `definitions/tables/retry/cases.ml`. That the batch is the one the commit was called with is held by each SDK's own tests.*

## Cancellation

The dispatcher does not stop a running job. It relays the request, and the
worker stops.

- **X1.** A `job:cancel-requested` that names the held job is signalled to
  the work. When the work stops, the worker emits `job:cancel`, with the
  units it finished, and is idle.
  *Held by `worker/cancel`.*
- **X2.** A `job:cancel-requested` that names another job is ignored.
  *Held by `worker/cancel`.*

## Liveness

- **V1.** A worker can say, at any moment: when it last received a
  `job:queued`, matching or not, one its transport refused among them; when
  it last claimed a job; when it last settled one; when it was last active;
  the job it holds and since when; and how many jobs it has completed.
  *Held by `worker/vitals`, `worker/claim-on-refused-announcement`.*
- **V2.** A held job that shows no activity for `heldJobStallMs` is stalled.
  A worker looks every `heldJobStallCheckMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)) and reports a stall
  when it finds one; what its host does then is the host's. An idle worker
  is never stalled, and neither is a job that keeps reporting, however long
  it runs. A worker too wedged to look is caught by the dispatcher's own
  sweep of running jobs ([JOBS.md § Periodic work](./JOBS.md#periodic-work)).
  *Held by `worker/stall`.*

## Traces

A worker that exports telemetry sends each message in the trace of the work
that sent it, and receives each frame in the trace it was sent under
([`definitions/tables/sdk_telemetry/telemetry.ml`](../definitions/tables/sdk_telemetry/telemetry.ml)).
A dispatcher that exports answers a claim in the trace of the claim
([`dispatcher/environment`](../conformance/ocaml/dispatcher/environment.ml)).

- **T1.** A claim begins a trace of its own: it is in the trace of no job
  the worker held before it. Whatever a worker's code was doing when it
  settled a job, the claim the SDK makes next starts from no span of that
  job. The job a claim hands over is run in the trace of that claim:
  what reads `job:claimed` and gives the job to the worker's code does so in
  the context of the reply that carried it, so a worker's span for the job
  continues that trace. So each job a worker runs has a trace of its own: its
  claim, the reply that handed it over, the worker's span for it, and every
  message the job sends. In every SDK a held job states the trace its reply
  arrived in. Where the language carries context from the code that hands a
  job over to the code handed it (TypeScript at the hand-over, Python inside
  `async with job`), the job's code also runs in it. In TypeScript what the
  job states is the trace OpenTelemetry has active as the reply arrives: in a
  process that has set up no OpenTelemetry none is active, so each job it
  holds is one whose reply carried no trace. In Rust, Python, Go and Kotlin it is what the reply's frame carried,
  whatever the process has set up. A job whose reply carried no trace has a
  trace of its own all the same: the SDK begins a fresh one for it where it
  reads the reply, which the held job states, and every message the job
  sends is sent in it, those the SDK makes for it among them (R3's
  `job:fail`, a stop's). It is the trace of no claim, of no other job and of
  nothing the worker's code was doing, and a job never sends a message under
  no trace. Every message a held job sends is sent in the job's trace,
  whatever trace the code that sends it is in. A span of the job's trace
  that is active where the code sends it is kept, so a worker's own spans
  for the job hold its messages; a span of another trace, or none, gives
  way to the job's. So a held job always states a trace. The OpenTelemetry tracer the
  process has installed begins that fresh trace as the span the SDK reads
  the reply in (`bus.recv:job:claimed`,
  [`definitions/tables/sdk_telemetry/telemetry.ml`](../definitions/tables/sdk_telemetry/telemetry.ml)),
  with no parent, so the operator's sampler sets its sampled flag. Where no
  tracer is installed the SDK writes it unsampled, with trace-flags `00`: W3C trace context's sampled flag says the
  caller may have recorded trace data, and with no tracer nothing records it.
  *Held by `worker/job-trace`, `worker/job-trace-traceless`, `worker/job-trace-untraced`, `worker/job-trace-dropped`, `worker/job-trace-elsewhere`, `worker/commit-peer-unavailable`.*
