# Worker conformance suite

A black-box suite for workers. A worker written on an SDK is put through one
corpus of cases against a real gateway, with the suite playing the
dispatcher, and must do on the wire, and report to its author, what
[the worker contract](../../contract/WORKER-CONTRACT.md) says. The
corpus is data: a case is a JSON file, the same file for every language,
which the compiler prints from its value in
[`../../definitions/corpus/worker`](../../definitions/corpus/worker) (`make generate`).
What differs per language is a **worker driver**, a small program that turns
the suite's operations into calls on that SDK's worker surface and writes
back what happened.

The suite imports nothing from an SDK. What names one is the `worker` of its
entry in `sdks`, in the run's [implementations file](../README.md#implementation-manifest).
An SDK with no worker surface has no entry, and the suite does not run it.

The suite runs on the OCaml harness
([ocaml/worker](../ocaml/worker/worker_suite.ml)): every case in
[definitions/corpus/worker/cases/](../../definitions/corpus/worker/cases/), for every SDK that has a worker driver, on each signal
plane.

The case format, the steps, the values and the backend directives are the
SDK suite's ([sdk/README.md § A case](../sdk/README.md#a-case)), and so is
the runner ([harness/sdk_case.ml](../ocaml/harness/sdk_case.ml)). This document states only what
the worker suite adds.

## What every case holds a worker to

A worker's requests are read as a transcript, every one, in order, as a wire
case reads a client's. So whatever a case is about, it also fails a worker
that:

- claims when the case does not expect a claim: while it holds a job, while
  a claim is in flight, before its client's list is answered, or with no idle
  moment to claim at;
- lists its client's workers when the case does not expect it to, or while a
  list is unanswered;
- ends an attempt twice, or says anything of a job that the case does not
  account for;
- says anything of a job under a scope, or without its attempt: each message
  is compared whole;
- sends a payload the gateway refuses: the gateway is the real one, and holds
  `job:register-workers`, `job:claim`, `job:report-progress`,
  `job:checkpoint`, `job:settle` and `job:status-requested` to their schemas;
- says it claimed a job, was refused, was signalled or stalled when the case
  does not expect it to;
- reports a failure with a code
  [`definitions/tables/errors/codes.ml`](../../definitions/tables/errors/codes.ml) does
  not list.

A case that states `telemetry` runs the worker exporting, as an SDK case does
([sdk/README.md § A case](../sdk/README.md#a-case)), and once the driver has
exited holds what it exported to the rows of
[`definitions/tables/sdk_telemetry/telemetry.ml`](../../definitions/tables/sdk_telemetry/telemetry.ml)
for the bus, which is all a worker reaches. A `recorded` case also holds the
worker to a trace of its own for each job, read from the trace each of its
claims was sent under and from the spans its driver opened around the jobs it
was handed. So it fails a worker that:

- sends two claims in one trace, or a claim under no trace;
- sends a claim in the trace of a span opened for a job that claim did not
  hand over;
- runs a job outside the trace of the claim that handed it over;
- sends a message of a job from its driver's span for the job in a span
  that span does not hold, where the case runs every operation of the job
  in that span.

A job the backend hands over by `carry`, in a frame that carries no trace,
has a trace of its own all the same (WORKER-CONTRACT T1), whatever tracer the
worker runs with: unlike a frame delivered to a subscriber, which is in no
trace when nothing records its `bus.recv` span. So every case fails a worker
that sends a message of such a job under no trace, sends that job's messages
in more than one trace, or in the trace of a claim or of another job, or
sends one sampled where no tracer records the `bus.recv:job:claimed` span it
read the job in (no `telemetry`, or `dropped`), or unsampled where one does
(`recorded`). A `recorded` case also fails a worker whose fresh trace is not
that of a `bus.recv:job:claimed` span it exported with no parent, or that
runs the job in a span of another trace than its messages'.

A held job sends every message in its own trace, whatever trace the code
that sends it is in. A case has its driver run an operation of the job in
another trace (`continuing`, [The worker driver](#the-worker-driver)), and
every case fails a worker that sends a message of a job in a trace it was
run in that way. A `recorded` case also fails a driver that exported no span
in that trace, so a driver that never entered it does not pass for a worker
that kept out of it.

## The backend

The gateway is the real one, on each signal plane. **No dispatcher runs.**
The suite's participant listens for what a worker asks of the queue
(`job:register-workers`, `job:claim`, `job:settle`, `job:status-requested`)
and answers each as a case tells it to: with a job, with `none-pending`, with
a refusal, with a reply that names no job, or not at all. It announces jobs
(`job:announce`) the same way, a stop asked for among what they say. So a
case can put a worker in front of an answer a correct dispatcher never
gives.

The gateway exports its telemetry, to a receiver nothing reads, because a
gateway carries a trace from the frame it is sent to the frame it delivers
only when it exports. The participant answers a claim in the trace of the
claim, as a dispatcher does. So the reply that hands a job over reaches a
worker that exports in the trace of the claim it answers.

The worker signs in as an agent.

## The worker driver

The protocol is the SDK suite's
([sdk/README.md § The driver protocol](../sdk/README.md#the-driver-protocol)):
one JSON object per line each way, an answer for each operation, and what the
worker observes written as it happens.

| `op` | Arguments | `ok` |
|---|---|---|
| `open` | `baseUrl`, `token`, `timing`, and `commits` when the worker will commit annotations | `null`. The stream it opens names what a worker's stream names, and with `commits` the reply channels a commit awaits as well; a case states which channels those are. A second `open` is a new client: the one before it closes, and says nothing first |
| `close` | | `null`, once the worker has stopped: it is listed as one that takes no more, what it holds is let go of, and the stream is closed after |
| `claim` | `accepts`: the filters of the jobs the worker takes; `engine` and `limits` when given. None: the worker the driver made before | `null`. The driver makes its worker and gives it to its client, which says who works here and claims, and claims from then on at every idle moment |
| `limits` | `limits` | `null`. The worker's engine has these limits from now on |
| `progress` | `percentage`, and `message` when given | `null` |
| `checkpoint` | `completedUnits`, `unitCursors` | `null` |
| `commit` | `resourceId`, `annotations`, and `instrument` when given | `null`, once the batch is established for the held job. It fails when the batch is not established or the record refuses it |
| `complete` | `result`, and `instrument` when given | what the queue answers, `{accepted, job}`. The held job's attempt is over |
| `fail` | `error`, and `failureClass`, `completedUnits`, `unitCursors`, `instrument` when given | what the queue answers. The attempt is over |
| `release` | `completedUnits`, `unitCursors`, `instrument` when given | what the queue answers. The attempt is over |
| `vitals` | | the worker's vitals |
| `subscribe-resource` | `resource` | `null`. The worker's stream takes a hold on the resource's scope |
| `sync` | | `null`, after everything the worker reported before it |

It writes, as they happen, beside the transport's `state` and `error` lines:

| Line | Meaning |
|---|---|
| `{"claimed": {...}}` | the worker holds a job: its [`HeldJobRecord`](../../definitions/schemas/client/types/held_job_record.ml), every member of it, as the worker read it from the claimed job, and its `description`, the params the worker hands out as its verb's ([`ConformanceHeldJob`](../../definitions/schemas/conformance/conformance_held_job.ml)) |
| `{"refused": {"code": "...", "detail": "..."}}` | a claim, or a list of workers, was refused; `code` is absent when the worker refused the reply itself |
| `{"signalled": "<jobId>"}` | that a stop was asked for of the held job, or that its attempt is over, was signalled to the work |
| `{"stalled": "<jobId>"}` | the held job has stalled |

**A driver runs each job in a span of its own**, as a worker's code does:
`job:{jobType}`, carrying the job's id as `job.id`, opened where the job is
handed to it and ended once its attempt is over. Everything it does for
the job it does in that span. Started with `OTEL_EXPORTER_OTLP_ENDPOINT` in
its environment, a driver installs a tracer and exports its telemetry there,
as an SDK's driver does
([sdk/README.md § The driver protocol](../sdk/README.md#the-driver-protocol)),
its sampler dropping every span when `OTEL_TRACES_SAMPLER` is `always_off`.

**An operation given `continuing` is run in another trace**, as a worker's
code serving something else runs it. `progress`, `checkpoint`,
`commit`, `complete`, `fail` and `release` each take `continuing`, a W3C
`traceparent`. The driver runs the operation in a span of its own,
`elsewhere`, whose parent is that trace context, and not in its span for the
job. The `elsewhere` span carries no `job.id`.

**The end of its input is not a stop.** When the suite is done with a driver
it ends the driver's input, and the driver exits as a worker that is killed
does: it says nothing more, of a job it holds or of anything else. Only
`close` stops the worker. A case that ends with a job held therefore ends
with no `job:settle`, and a driver that let go of one there would fail the
case.

`open`'s `timing` overrides rows of
[`definitions/tables/client/timing.ml`](../../definitions/tables/client/timing.ml), so a
case does not wait out ten seconds or fifteen minutes. A worker case may name
only the rows a worker reads: a row of the transport's record or of the
client's (`record` `transport`, such as `reconnectMs`, `lazyRemoveMs` and
`lingerMs`, and `record` `client`, such as `jobAskAgainMs`) and a
member of `ClaimOptions` (`jobClaimTimeoutMs`, `heldJobStallMs`,
`heldJobStallCheckMs`, `markCommitTimeoutMs` and `markCommitAgainMs`). The
compiler refuses a case that names another, and a driver applies every one a
case names.

## Steps a worker case adds

| Step | Meaning |
|---|---|
| `{"claimed": {...}}` | the next job the worker says it holds is this one |
| `{"refused": {...}}` | the next refusal it reports is this one: `{"code": "..."}`, or `{}` for one it made itself |
| `{"signalled": "<jobId>"}` | the next signal it says was given is of this job |
| `{"stalled": "<jobId>"}` | the next stall it reports is of this job |

By the end of a case the worker has reported none of these that the case
did not expect, and neither has it by the end of a `quiet` step: a worker
that is quiet has told the suite nothing the case has not read.

## The cases

| Case | Rules of the contract |
|---|---|
| `claim-on-start` | S1, G1, C1, R1, R3 |
| `limits` | G1, G2 |
| `registration-refused` | G3 |
| `held-before` | G4, Q4 |
| `claim-on-announcement` | C1, C5 |
| `claim-on-reopen` | G2, C1 |
| `one-claim-in-flight` | C2, C3 |
| `announcement-while-held` | C4 |
| `none-pending` | C6 |
| `refusal` | C7 |
| `not-registered` | G2, C7 |
| `handover` | C8 |
| `malformed-reply` | C9 |
| `claim-timeout` | C10 |
| `claim-on-refused-announcement` | C11, X1, V1 |
| `resource-job` | R1, R3 |
| `checkpoint-read` | R2 |
| `malformed-params` | R3, L8 |
| `lifecycle` | C1, R3, L1, L2, L3, L5, L8 |
| `text-job` | R3, L2, L3 |
| `fail` | L3, L4, L8 |
| `end-said-again` | L5 |
| `end-refused`, `end-not-found` | L6 |
| `end-owed` | L7 |
| `commit-stop-asked`, `commit-stopped` | L9 |
| `stop-while-held` | Q1, L8 |
| `stop-while-idle`, `stop-while-claiming` | Q1 |
| `stop-while-ending` | Q2 |
| `stop-unanswered` | Q3 |
| `commit-acknowledged` | L1, L8, A1, A4 |
| `commit-empty` | A4 |
| `commit-ack-lost`, `commit-ack-unreadable`, `commit-ack-unreadable-twice`, `commit-never-acknowledged` | A5 |
| `commit-peer-unavailable` | A5, T1 |
| `commit-gateway-unavailable`, `commit-given-up`, `commit-time-spent` | A5 |
| `commit-refused`, `commit-refused-at-last`, `commit-forbidden` | A5 |
| `stop-asked` | L3, X2, X4 |
| `stop-asked-before` | X2 |
| `stop-missed` | X1, X2 |
| `no-longer-held` | L5, X1, X3 |
| `vitals` | V1 |
| `stall` | L2, V2 |
| `job-trace`, `job-trace-traceless`, `job-trace-untraced`, `job-trace-dropped`, `job-trace-elsewhere` | T1 |

Nothing holds the two to each other: that every case is named by a rule of
the contract, and that a case's `source` names a section in which a rule is
held by it, is kept by hand.

## What the suite cannot show

| Rule | Why no case holds it |
|---|---|
| A2, A3, an annotation's `id` | The suite plays the record, so it cannot show what the record does with an `id`, or with none: that is held by the [Archivist suite](../ocaml/archivist/README.md). And no driver builds an annotation: a case hands it one already made. |
| G1, G2, a program with more than one worker | A driver has one. That a client lists all it was given, and has one list unanswered for all of them, is held by each SDK's own tests. |
| L4, that an `error` is cut to its longest | Each SDK's own tests hold it. |
| L9, that the end or the stop itself ends the commit | `close` closes the stream once the worker has stopped, and that ends a commit that waits, whatever the worker did, so the case shows only that the stop does not wait for it. An SDK may keep its caller from ending a job in the middle of a call of its own, as Rust's borrow of the held job does. Each SDK's own tests hold the rest. |
| A5, that a commit is sent again after `rate-limited` | The emit makes its own attempts at a 429 first, over seconds, so the case would be slow. The [`follow` rule's cases](../../definitions/tables/retry/cases.ml) hold that the code is one of them. |
| A5, that the batch is the one the commit was called with | A driver is handed a batch and changes nothing of it. Each SDK whose caller can change its list holds it in its own tests. |

**For TypeScript, `handover` cannot fail by a fault in the worker.** Its
transport reports no change of state when a stream hands over, so a worker is
told nothing it could wrongly claim on: one that claims at every `open` it is
told of passes the case. The case holds C8 for an SDK whose transport does
report a handover.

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
./conformance/ocaml/_build/default/bin/main.exe worker --implementations /absolute/path/to/implementations.json
```

The suite runs four workers unless `-j` says otherwise.
