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

A worker is anybody who takes jobs as they come. It signs in as an agent,
whose account needs no role
([RBAC.md § A worker is no service](./RBAC.md#a-worker-is-no-service)). What it is called is the `name`
in its token, which is its issuer's to give
([EVENT-BUS.md § Identity](./EVENT-BUS.md#identity-_userid-is-gateway-stamped)).
It holds one job at a time. A process that runs several jobs at once runs
several workers, and they share one sign-in and one stream: the Worker
service is one agent, with a worker for each engine it runs
([WORKER-SERVICE.md § The agent](./WORKER-SERVICE.md#the-agent)).

**A worker is its program's, and outlives a client.** The program makes one
for each of its loops when it starts: the id it claims by, what it takes, the
engine it does it with, and that engine's limits. It gives the worker to
`job.claim` of whatever client it has, and to the next one's when that client
is gone. So a worker that signs in again is the same worker, and the job the
queue has it hold is its own.

**An account runs one program, with one client at a knowledge base at a
time.** What a client says of its account's workers takes the place of what
was said before ([below](#saying-who-works-here)), so two on one account
would each end what the other holds.

A worker does four things, and this document is about those: its client
**says who works here**, it **claims** a job, it says how its **attempt** goes
and how it ended, and it **follows** the job it holds. The work itself
(reading a resource, calling a model, deciding what to annotate) is the
worker's own and is not specified here, except for one thing every worker that
commits annotations must do ([Committing annotations](#committing-annotations)),
and for the trace a worker that exports telemetry runs a job in
([Traces](#traces)).

## The stream

- **S1.** A worker's stream names the reply channels of the operations it
  awaits, and the channel it reads: the `names` of
  [`definitions/tables/client/surface.ml`](../definitions/tables/client/surface.ml)'s
  `jobClaimChannels`, and of `jobCommitChannels` for a worker that commits.
  It names no channel it does not read.
  *Held by `worker/claim-on-start`.*

## Saying who works here

- **G1.** A client says which workers its program runs before any of them
  claims: [`job:register-workers`](./JOBS.md#jobregister-workers), with every
  worker it was given, each by its `id`, what it `accepts`, and its `engine`
  and `limits` where it has them. It names itself by an id it makes when it
  begins, and counts what it says so from 1.
  *Held by `worker/claim-on-start`, `worker/limits`.*
- **G2.** It says so again when its stream opens again, when a worker is given
  to it or taken from it, when a worker's limits become known or change, and
  when a claim is refused because the queue has no such worker
  ([C7](#claiming)). One is unanswered at a time. Whatever asks for another
  meanwhile has it say so once more when that one is answered, as things are by
  then.
  *Held by `worker/claim-on-reopen`, `worker/limits`, `worker/not-registered`.*
- **G3.** One that fails is reported as a refusal, with its code. It is made
  again after `jobAskAgainMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)),
  if the `follow` rule names that code
  ([`definitions/tables/retry/rules.ml`](../definitions/tables/retry/rules.ml)),
  and otherwise when something else asks for one. It waits `jobClaimTimeoutMs`
  for its answer.
  *Held by `worker/registration-refused`.*
- **G4.** The answer says what the account's workers hold. A job claimed by a
  worker that this client was not given was claimed by an earlier run of the
  program, which is over. The client ends that attempt: `failed`, with
  `failureClass` `transient`, and as its `error` "The program that was doing
  this job ended without saying how it went." It says it as
  [L5](#the-attempt) has it, and its workers claim once it is answered. So a
  worker that is killed says how its jobs ended when it next starts, and they
  are tried again if their budget allows. A job the account took by its id is
  in no such answer, and is ended by whoever took it.
  *Held by `worker/held-before`.*

## Claiming

A claim is [`job:claim`](./JOBS.md#jobclaim) with the worker's id. The queue
answers with a job that the worker takes, which it holds from then on, or with
`none-pending`. A worker that holds one already is given that one again.

- **C1.** A worker claims when it becomes idle, and at no other time. It
  becomes idle when a list that names it is answered
  ([G1](#saying-who-works-here)) and it holds nothing, when the end of its
  attempt is answered, and when an announcement wakes it ([C5](#claiming)).
  *Held by `worker/claim-on-start`, `worker/lifecycle`, `worker/claim-on-announcement`, `worker/claim-on-reopen`.*
- **C2.** One claim is in flight at a time.
  *Held by `worker/one-claim-in-flight`.*
- **C3.** An announcement that would wake a worker, and arrives while its
  claim is in flight, earns exactly one more claim, made when the first is
  answered with no job.
  *Held by `worker/one-claim-in-flight`.*
- **C4.** While a worker holds a job no announcement has it claim. The end of
  its attempt does.
  *Held by `worker/announcement-while-held`.*
- **C5.** Two announcements ([`job:announce`](./JOBS.md#jobannounce)) wake a
  worker: of a job that is `pending` and that it takes, and of one that is
  `running` and whose `worker` it is, for then the answer to its claim was
  lost. The worker compares a job with what it `accepts` as the dispatcher
  does, and
  [`definitions/tables/jobs/filter_cases.ml`](../definitions/tables/jobs/filter_cases.ml)
  is the table both answer alike. It does not look at whom a job was asked of:
  the queue answers that.
  *Held by `worker/claim-on-announcement`.*
- **C6.** `none-pending` is not a fault. The worker waits for its next idle
  moment and reports the answer to nobody.
  *Held by `worker/none-pending`.*
- **C7.** Any other refusal is reported with its code. The claim is made again
  after `jobAskAgainMs` if the `follow` rule names that code, or before then
  if something wakes the worker; and otherwise at its next idle moment. One
  refusal is no fault either: `not-registered` says that the queue has no such
  worker, as after it lost what it was told. The client says again who works
  here, and the worker claims once that is answered. A claim refused so right
  after is reported as any other.
  *Held by `worker/refusal`, `worker/not-registered`.*
- **C8.** A stream that hands over to a new connection without closing has
  not opened again, and causes no claim.
  *Held by `worker/handover`.*
- **C9.** A reply to a claim that names no job id, no job type, no attempt or
  no parameters is refused where it arrives, reported as a refusal, and never
  run. The worker goes on claiming. A reply that names all four, whose
  parameters are not its job type's, names a job to end:
  [R3](#the-claimed-job).
  *Held by `worker/malformed-reply`.*
- **C10.** A claim waits `jobClaimTimeoutMs` for its answer. One not answered
  by then is reported as a refusal, `bus.timeout`, which the `follow` rule
  names.
  *Held by `worker/claim-timeout`.*
- **C11.** An announcement the worker's transport refused
  ([`definitions/tables/bus/frame_cases.ml`](../definitions/tables/bus/frame_cases.ml)) was received
  all the same, and may have been of any job. It wakes a worker as one that
  matches would, and has a worker that holds a job ask how that job stands
  ([X1](#following-the-job-it-holds)).
  *Held by `worker/claim-on-refused-announcement`.*

## The claimed job

- **R1.** The job's id, its type, its parameters, its attempt and its retry
  budget are the claimed job's: `metadata.id`, `metadata.type`, `params`,
  `attempt`, `metadata.retryCount` and `metadata.maxRetries`. What a job that
  yields a resource is to make it from is not in the job, which everybody is
  given: it stands beside it in the reply, as `context`, and the worker holds
  it with the rest of the parameters.
  *Held by `worker/claim-on-start`, `worker/resource-job`.*
- **R2.** `metadata.completedUnits` and `metadata.unitCursors` are the
  checkpoint earlier attempts left, and a worker resumes from them: a
  finished unit is not done again, and an unfinished one continues from its
  cursor. `completedUnits` is what says a unit is finished, and a cursor
  never says so: `unitCursors` holds the furthest each unit begun got, with
  what it had counted there, and a finished unit's is where it ended. So a
  worker that does not do a finished unit again can still count it, by that
  cursor. Absent, each reads as none; a finished unit the job holds no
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
  one. It ends the attempt at once ([L3](#the-attempt)): `failed`,
  `failureClass` `deterministic`, no checkpoint, and as its `error` "the
  params of a `<jobType>` job are not `<schema>`'s: " and then the first
  fault, by its way within the params, in the words every SDK says one in
  ([`definitions/tables/client/fault_words.ml`](../definitions/tables/client/fault_words.ml),
  [TRANSPORT-CONTRACT.md](./TRANSPORT-CONTRACT.md),
  definitions/tables/client/surface.ml's `faultOf`). Parameters that are wrong are wrong at
  every attempt. A refusal, as [C9](#claiming)'s, would leave the worker
  holding the job. The worker then goes on claiming. Such a job reaches a
  worker only around the gateway's and the dispatcher's checks of a
  `job:create` ([JOBS.md § `job:create`](./JOBS.md#jobcreate)). A job the
  worker does hand out gives its params as it read them, that schema and
  without what the dispatcher adds: the held job's `description`
  ([definitions/tables/client/surface.ml](../definitions/tables/client/surface.ml)'s `heldJob`).
  Whoever holds it reads them there, and does not read `params` again.
  *Held by `worker/malformed-params`, `worker/claim-on-start`,
  `worker/lifecycle`, `worker/resource-job`, `worker/text-job`.*

## The attempt

A worker does a job in one **attempt**, which is open from its claim until it
is ended. What an attempt is, and what the dispatcher does with what is said of
one, is [JOBS.md § Who holds a job](./JOBS.md#who-holds-a-job).

- **L1.** Everything a worker says or writes for a job names the job and the
  attempt, `jobId` and `attempt`, as the claimed job states them: its
  progress, its checkpoints, each commit and upload, and its end. It counts for
  that attempt alone. Every such message is emitted globally, and none carries
  a scope.
  *Held by `worker/lifecycle`, `worker/commit-acknowledged`.*
- **L2.** While it works a worker may emit `job:report-progress` and
  `job:checkpoint`, any number of each. Neither is answered. A checkpoint
  carries the units finished, and a cursor for each unit begun. One that names
  a unit finished carries that unit's cursor, where it ended: the dispatcher
  keeps it ([JOBS.md § Checkpoints](./JOBS.md#checkpoints)), and it is what a
  later attempt counts the unit by. Each one emitted counts as activity
  ([Liveness](#liveness)).
  *Held by `worker/lifecycle`, `worker/stall`, `worker/text-job`.*
- **L3.** A worker ends each attempt with one
  [`job:settle`](./JOBS.md#jobsettle), once everything it wrote for the job is
  answered. It says that the job is done (`completed`), with a result that is
  its verb's: a `mark` job's counts, how a `yield` job's resource was written,
  what became of the anchored text it was to add, or a decline. Or it says that
  it could not do it (`failed`), with the `error`, the failure's class where it
  knows it ([JOBS.md § Retries](./JOBS.md#retries)), and the checkpoint where
  there is one. Or it lets go of the job (`released`), with the checkpoint
  where there is one.
  *Held by `worker/lifecycle`, `worker/fail`, `worker/text-job`, `worker/stop-asked`.*
- **L4.** A worker does not say whether a job is tried again: the dispatcher
  decides it, and the answer shows it, by the job as it stands. An `error`
  longer than its schema allows
  ([`JobError`](../definitions/schemas/components/schemas/job_error.ml)) is cut
  to that length by the client that says it.
  *Held by `worker/fail`, and, for the length, by each SDK's own tests.*
- **L5.** An end is said until it is answered. Each time is a request of its
  own, which waits `jobClaimTimeoutMs`; one that fails with a code the `follow`
  rule names is made again after `jobAskAgainMs`. Until then the worker holds
  the job, and says nothing else of it, whatever it is told meanwhile. So work
  that is done is never lost because nobody could write that it is. The answer
  gives whether the attempt is over as was said, and the job as it stands, and
  the call that ended it gives both. Either way the worker is idle
  ([C1](#claiming)).
  *Held by `worker/end-said-again`, `worker/lifecycle`, `worker/no-longer-held`.*
- **L6.** Any other refusal is of what was said. One of a `completed` is said
  as a `failed` with the refusal's words as its `error`; one of a `failed` or a
  `released` as a `failed` with its `error` alone, or the refusal's words where
  it had none. The call then fails with the first refusal, once that is
  answered or refused, and the worker is idle. `not-found` is an answer: the
  queue has no such job, nothing is left to end, and the call fails with it.
  *Held by `worker/end-refused`, `worker/end-not-found`.*
- **L7.** An end that was not answered before the client closed fails that
  call as `bus.closed`, and is the worker's to say all the same. The next
  client the worker is given to says it once its list of workers is answered,
  before the worker claims.
  *Held by `worker/end-owed`.*
- **L8.** What a worker did a job with it says itself, as an `instrument`
  ([ARCHIVIST.md § What it was done
  with](./ARCHIVIST.md#what-it-was-done-with)): on each `mark:commit`, on the
  upload of what a `yield` job made, a resource or a text, and on the
  `job:settle` that ends the attempt. Each carries what the worker's code gave
  that call, and nothing where it gave none: a held job keeps none from one
  call for the next. So an end an SDK says of itself ([R3](#the-claimed-job),
  [L6](#the-attempt), [Q1](#stopping)) carries none. Neither progress nor a
  checkpoint takes one.
  *Held by `worker/lifecycle`, `worker/commit-acknowledged`, `worker/fail`, `worker/malformed-params`, `worker/stop-while-held`, and, for the upload, by `sdk/wire/content-upload` and `worker-service/yield`.*
- **L9.** A worker that ends its attempt while a commit of that job waits for
  the record ([A5](#committing-annotations)) does not wait with it. The commit
  ends: its request is abandoned
  ([TRANSPORT-CONTRACT § Requests](./TRANSPORT-CONTRACT.md#requests)), the
  batch is not sent again, and the commit fails as `bus.closed`. What was sent
  stays sent, so the record may yet hold the batch, if it came before the end
  did. A caller can abandon its commit as it can a request, in a wait between
  two sendings too: nothing more is sent, and nothing more is reported. A stop
  asked of the job ends no commit ([X2](#following-the-job-it-holds)).
  *Held by `worker/commit-stopped`, that a worker told to stop does not wait, by `worker/commit-stop-asked`, for a stop asked of the job, and by each SDK's own tests, for the rest.*

## Stopping

- **Q1.** A worker that is told to stop says that it takes no more jobs, and
  then lets go of the one it has. Its client says who works here once more
  ([G1](#saying-who-works-here)), listing the worker without its `id`, which
  is what says that it takes none now. Of each attempt that the answer shows
  the worker to hold it says `released`. So a job that a claim had been given
  when the worker stopped is let go of too, and nobody waits for that claim's
  answer. The job waits for somebody again, and has spent no retry.
  *Held by `worker/stop-while-held`, `worker/stop-while-idle`, `worker/stop-while-claiming`.*
- **Q2.** An end that is being said when the worker is told to stop is the
  attempt's end: the worker waits for its answer, and says nothing else of it.
  *Held by `worker/stop-while-ending`.*
- **Q3.** A stop says each thing once, and waits `jobClaimTimeoutMs` for each
  answer and no longer. What it could not say, the program's next start finds
  ([G4](#saying-who-works-here)).
  *Held by `worker/stop-unanswered`.*
- **Q4.** A worker that is killed, or dies, says nothing: it holds its job
  until its program starts again, and no clock takes the job from it.
  *Held by `worker/held-before`, `dispatcher/claim`.*

## Committing annotations

A worker that makes annotations commits them with `mark:commit`, a batch at
a time, for the job it holds. A held job commits for itself: an SDK's held job
has the call, and what follows is what that call does.

- **A1.** A commit for a job names it and the attempt it is made in, `jobId`
  and `attempt`. The record takes it from whoever holds that attempt, and only
  while it is open
  ([ARCHIVIST.md § Attribution](./ARCHIVIST.md#attribution)).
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

## Following the job it holds

The dispatcher does not stop a running job. Somebody asks for a stop, the job
says so, and the worker stops.

- **X1.** A worker follows the job it holds as any client follows one
  ([JOBS.md § Following a job](./JOBS.md#following-a-job)): by its
  announcements, of which the later is the one with the higher
  `metadata.revision`, and by asking for its status when it may have missed
  one. That is when its stream opens again, once its client's list is
  answered ([G2](#saying-who-works-here)), and when an announcement was refused
  ([C11](#claiming)). An ask that fails is made again as a follower's is.
  *Held by `worker/stop-missed`, `worker/claim-on-refused-announcement`, `worker/no-longer-held`.*
- **X2.** That a stop was asked for, which the job says as `cancelRequested`,
  is signalled to the work: once, whether an announcement says it, a status, or
  the job as it is claimed. When the work stops the worker ends its attempt:
  `released`, with the units it finished. The job is cancelled then. Work that
  is done by the time it hears of it is `completed` as ever.
  *Held by `worker/stop-asked`, `worker/stop-asked-before`, `worker/stop-missed`.*
- **X3.** That the attempt is over is signalled to the work too: the job is no
  longer `running` in it, or the queue has let go of the job. The worker says
  its end all the same, and the answer says how the job stands
  ([L5](#the-attempt), [L6](#the-attempt)).
  *Held by `worker/no-longer-held`.*
- **X4.** What is said of another job is ignored.
  *Held by `worker/stop-asked`.*

## Liveness

- **V1.** A worker can say, at any moment: when it last heard of a job that
  waits, one it takes or not, an announcement its transport refused among them;
  when it last was given a job; when it last ended an attempt; when it was last
  active; the job it holds and since when; and how many jobs it has completed.
  *Held by `worker/vitals`, `worker/claim-on-refused-announcement`.*
- **V2.** A held job that shows no activity for `heldJobStallMs` is stalled.
  A worker looks every `heldJobStallCheckMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)) and reports a stall
  when it finds one; what its host does then is the host's. An idle worker
  is never stalled, and neither is a job that keeps reporting, however long
  it runs, or one whose end waits to be answered ([L5](#the-attempt)). Nobody
  else looks: the dispatcher takes a job from its holder for no silence.
  *Held by `worker/stall`.*

## Traces

A worker that exports telemetry sends each message in the trace of the work
that sent it, and receives each frame in the trace it was sent under
([`definitions/tables/sdk_telemetry/telemetry.ml`](../definitions/tables/sdk_telemetry/telemetry.ml)).
A dispatcher that exports answers a claim in the trace of the claim
([`dispatcher/environment`](../conformance/ocaml/dispatcher/environment.ml)).

- **T1.** A claim begins a trace of its own, as each list of workers does: it
  is in the trace of no job the worker held before it. Whatever a worker's code was doing when it
  ended a job, the claim the SDK makes next starts from no span of that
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
  sends is sent in it, those the SDK makes for it among them (the end of R3, a
  stop's, and the question of X1). It is the trace of no claim, of no other job and of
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
