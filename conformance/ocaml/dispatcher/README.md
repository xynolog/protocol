# Dispatcher conformance suite

A black-box suite for the dispatcher. It starts dispatcher processes and
meets them only as the rest of Xynolog does: on the bus, through a real
gateway, and at the health port. It checks what they do against the job
protocol as [contract/JOBS.md](../../../contract/JOBS.md) states it, and
against the schemas `specs/` gives every channel.

A few cases go around that: they put a record in the queue's bucket
themselves, where
[`definitions/tables/jobs/storage.ml`](../../../definitions/tables/jobs/storage.ml)
has the queue keep them, since no frame leaves such a one there. It is a record
the dispatcher cannot read ([`clocks.ml`](clocks.ml)), a job of the same moment
as another, or one larger than a message may be ([`status.ml`](status.ml)).

The suite imports nothing from a dispatcher. What names one is `dispatcher`
in the run's [implementations file](../../README.md#implementation-manifest).
Xynolog's names the Rust dispatcher's binary, built in the consumer
repository.

## The world around a dispatcher

Each file runs its cases in a world of its own
([harness/dispatcher_world.ml](../harness/dispatcher_world.ml)):

- the trusted issuer ([harness/issuer.ml](../harness/issuer.ml)), which
  grants the dispatcher's service account;
- a gateway on the in-process plane, the dispatcher's only route to the bus;
- a JetStream broker for the queue ([harness/nats.ml](../harness/nats.ml)),
  fresh for every world, so the clocks a file sets are the ones the broker's
  objects are made with;
- the Archivist's Browser, answering the two vocabulary reads `job:create`
  makes over the bus, and the reads the dispatcher makes of the record's
  resources ([harness/record_standin.ml](../harness/record_standin.ml)), or
  absent, for the cases that need it gone. A case says which resources the record
  has and what their logs hold, and has the record's events told or not;
- the dispatcher ([harness/dispatcher.ml](../harness/dispatcher.ml)),
  started with `--config` and a
  [`DispatcherConfig`](../../../definitions/schemas/dispatcher/dispatcher_config.ml)
  document held to its schema, its clocks shrunk where a case needs them to
  act within a second. The harness refuses to start it with an environment
  variable that
  [`definitions/tables/service_environment/variables.ml`](../../../definitions/tables/service_environment/variables.ml)
  does not list for it and the document does not name;
- in four worlds, a proxy between the dispatcher and the gateway
  ([harness/client_proxy.ml](../harness/client_proxy.ml)), which refuses its
  announcements in the gateway's own words, keeps them waiting, or keeps it
  from the gateway altogether, for as long as a case says.

Cases play people, workers and sidecars. They emit through the gateway and
read the replies off their own streams. The operations they ask are those
the registry says the dispatcher answers. Every frame those streams carry
must be what the registry says its channel carries, and a case fails
otherwise, whatever it was about. After every case the world empties the
record and cancels whatever is still pending, because a claim names jobs by what they are, not
by id, and would otherwise hand one case's job to the next.

Every text a case holds is Protocol's: the dispatcher's refusals and the
error its sweep records from
[`definitions/tables/dispatcher/messages.ml`](../../../definitions/tables/dispatcher/messages.ml),
the refusals to start from
[`definitions/tables/service_environment/boot_refusals.ml`](../../../definitions/tables/service_environment/boot_refusals.ml)
and a refused document's fault from
[`definitions/tables/client/fault_words.ml`](../../../definitions/tables/client/fault_words.ml),
the gateway's `peer-unavailable` failure from
[`definitions/tables/gateway/messages.ml`](../../../definitions/tables/gateway/messages.ml), and each
job type's retry budget from
[`definitions/tables/jobs/budgets.ml`](../../../definitions/tables/jobs/budgets.ml).

## What it checks

- **A job's life** ([`lifecycle.ml`](lifecycle.ml)): admitted, workers woken
  for it, claimed and recorded, completed, and read back, end to end.
- **Admission** ([`create.ml`](create.ml)): what the gateway refuses at its
  door because it is not a job description (a parameter a job does not
  take, a value a job needs left out or empty), every check `job:create`
  makes and its refusal, the resource a job is recorded under, one that yields
  a text among them, the two reads, and a refusal that carries `peer-unavailable` when the Archivist is
  gone.
- **Announcements** ([`announce.ml`](announce.ml)): each change of a job is
  announced to everyone as the job's status is answered, with the revision
  that counts its writes; what is not announced; and one the gateway refuses,
  sent again.
- **Wake-ups** ([`queued.ml`](queued.ml)): workers are woken for a pending job
  with its description less its input, a job for a text with all of it, and
  with nothing the dispatcher added to it.
- **Claims** ([`claim.ml`](claim.ml)): only a worker may claim; a claim
  takes a job that matches one of its filters, each a partial job
  description, one for texts by the media type they are read from, and is atomic under simultaneous claims; the record a claim
  hands out; `job:assign`.
- **The rule for texts** ([`rules.ml`](rules.ml)): what the dispatcher asks
  for itself, for whom, under which id and in the rule's name; what it asks
  nothing for; whom it waits for, and that it waits for no job for bytes the
  resource had before; what became of a job that has it ask again,
  and when, or not; what it finds with no event to tell it, after a restart, and
  when the queue or the Archivist was gone; and when it pauses.
- **What a job needs** ([`needs.ml`](needs.ml)): a `mark` job is kept back
  until its resource has the text of its present bytes, whatever comes of those
  before, and wakes a worker at once then; it is ended,
  and why, where no text will come; nothing is handed out on a guess while the
  Archivist is away; and the record is asked for nothing again while a job waits,
  nor does a slow answer from it hold up another job.
- **The order of a claim** ([`order.ml`](order.ml)): what people asked for, as
  they asked for it, and then a rule's jobs, the newest first; and a text of a
  rule's that somebody's job waits for in that job's place, and still for
  whoever is behind the resource.
- **Concluding an attempt** ([`conclude.ml`](conclude.ml)), **progress and
  checkpoints** ([`progress.ml`](progress.ml)), **cancellation**
  ([`cancel.ml`](cancel.ml)) and **status** ([`status.ml`](status.ml)): each
  transition, its merge rules, and no effect on a job not in the state it
  needs; a cancellation's record of who asked, and its `job:conclude`; and
  every job the queue has listed, a page at a time, each page as large as a
  message may be.
- **The clocks** ([`clocks.ml`](clocks.ml)): the wake-up tick, once for each
  kind of job that waits, the
  dead-worker sweep, the error it records, its `job:conclude` and its
  announcement, how often progress is written, and retention: a finished job,
  and a record the dispatcher cannot read, let go of and said to be, last of
  all that is said of it, and no longer listed or known from the end of its
  window.
- **Restarts, the broker and the gateway** ([`restart.ml`](restart.ml)): the
  queue outlives its dispatcher, the next one announces how each job stands,
  and the dispatcher rides out its broker restarting, but not a change of
  credentials, and its gateway going away. Any number of jobs may wait,
  whatever the broker's consumer was made to hold back.
- **Boot** ([`boot.ml`](boot.ml)): every refusal to start, in the table's
  words and its line, the health answer, given to `GET /health` alone and
  `404` with no body to anything else, and a clean stop.
- **Environment** ([`environment.ml`](environment.ml)): what each variable
  `definitions/tables/service_environment/variables.ml` lists for the
  dispatcher changes, and that a reply continues its request's trace.
- **Telemetry** ([`observability.ml`](observability.ml)): the `bus.recv` and
  `bus.emit` spans a job's frames make, the queue's size by every status the
  spec gives a job, a rule's resources by every outcome, and, last, everything exported held, in both directions,
  to the rows of
  [`definitions/tables/service_telemetry/telemetry.ml`](../../../definitions/tables/service_telemetry/telemetry.ml)
  that list the dispatcher and the rows of
  [`definitions/tables/sdk_telemetry/telemetry.ml`](../../../definitions/tables/sdk_telemetry/telemetry.ml)
  for the SDK transport it reaches the bus through, and to the table's
  `resource`: exported under exactly the keys it lists for the dispatcher,
  with `xynolog.kb` the DID of the knowledge base its document names. Its
  cases run solo, in order, on one world.

Behaviour JOBS.md lists as a known defect is not pinned by any case. A case
the dispatcher this suite is held to is known to fail says why, and fails
the run once it passes.

## Running it

The implementation and its drivers are built in their owning repository and
named in an implementation manifest. This suite does not build consumer
code. `nats-server` must be on `PATH`. From the repository's root:

```bash
dune build --root conformance/ocaml
```

```bash
./conformance/ocaml/_build/default/bin/main.exe dispatcher --implementations /absolute/path/to/implementations.json
```

The suite runs four workers unless `-j` says otherwise.
