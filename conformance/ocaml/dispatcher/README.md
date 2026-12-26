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
- an Archivist, stood in for by the harness
  ([harness/record_standin.ml](../harness/record_standin.ml)). It answers the
  two vocabulary reads `job:create` makes over the bus. It keeps the log of each
  job's resource and answers `job:append` from it, as
  [ARCHIVIST.md](../../../contract/ARCHIVIST.md#a-job) has it, or refuses, or
  writes and does not say so, or says nothing, where a case wants that. It is
  absent for the cases that need it gone. The program holds the Steward too,
  whose reads it answers for a record with nothing in it, so the queue has no job
  but those a case asks for;
- the dispatcher ([harness/dispatcher.ml](../harness/dispatcher.ml)),
  started with `--config` and a
  [`DispatcherConfig`](../../../definitions/schemas/dispatcher/dispatcher_config.ml)
  document held to its schema, its clocks shrunk where a case needs them to
  act within a second or so. The harness refuses to start it with an environment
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
otherwise, whatever it was about. After every case the world cancels
whatever is still pending, because a claim names jobs by what they are, not
by id, and would otherwise hand one case's job to the next.

Every text a case holds is Protocol's: the dispatcher's refusals, and the
error it records of a job given back once its resource was made, from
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

- **A job's life** ([`lifecycle.ml`](lifecycle.ml)): asked for, claimed, done
  and read back, end to end, with the log of its resource beside it.
- **Admission** ([`create.ml`](create.ml)): what the gateway refuses at its
  door because it is not an ask for a job (no key, a parameter a job does not
  take, a value a job needs left out or empty), every check `job:create` makes
  and its refusal, the id a job has, whom it is asked of, the resource it is
  recorded under, the two reads, and a refusal that carries `peer-unavailable`
  when the Archivist is gone.
- **What a rule asks for** ([`ask.ml`](ask.ml)): `job:ask` makes the job under
  the id it states, for whom and by which rule it says, once however often it is
  said; by the checks of a `job:create`; and from a service alone.
- **Taking a job by its id** ([`take.ml`](take.ml)): who is given it, who is told
  that they are not and why, and that a copy of the request that comes late takes
  nothing.
- **What it was done with** ([`instrument.ml`](instrument.ml)): each request that
  may say so has it recorded with its event.
- **An account's workers** ([`workers.ml`](workers.ml)): the list each account
  registers, whole each time, the jobs they hold in the answer, and what the
  gateway refuses of one.
- **Claims** ([`claim.ml`](claim.ml)): only a worker its account has registered
  is given a job; it is one that matches what the worker takes; one job goes to
  one of many claims at once; and a worker that has one is given that again.
- **What a claim passes over** ([`waits.ml`](waits.ml)): a `mark` job while its
  resource's text waits to be made or a worker makes it, whoever asked for it,
  and of two such jobs only for the one asked for last; how each end of that lets
  it go, and wakes a worker at once; what it does not wait for; and that it is a
  pending job like any other meanwhile, after a restart as well.
- **The order of a claim** ([`order.ml`](order.ml)): what was asked of the
  claiming account by name, then what people asked for, as they asked for it, and
  then a rule's jobs, the newest first; and a text that somebody's job waits for
  in that job's place, and still for whom it was asked.
- **The end of an attempt** ([`settle.ml`](settle.ml)): that it is its holder's to
  say, for the attempt that is open; and what each of the three ends comes to, by
  the retries that are left, a stop that was asked for, and what was made for the
  job.
- **The record comes first** ([`record.ml`](record.ml)): when the Archivist does
  not answer, cannot write, has written and was not heard, or has no such
  resource, each request comes to what the log says once it is sent again.
- **What is said twice** ([`again.ml`](again.ml)): an end, a stop and an ask are
  so once, however often they are said and however the job stands by then.
- **Cancellation** ([`cancel.ml`](cancel.ml)), **progress and checkpoints**
  ([`progress.ml`](progress.ml)) and **status** ([`status.ml`](status.ml)): who
  may, what it changes, and what it leaves as it was; and every job the queue has
  listed, a page at a time, each page as large as a message may be.
- **Announcements** ([`announce.ml`](announce.ml)): each change of a job is
  announced to everyone as the job's status is answered, with the revision
  that counts its writes; what is not announced; a job that the queue does not
  have, said to be let go of when somebody names it; and an announcement the
  gateway refuses, sent again.
- **The clocks** ([`clocks.ml`](clocks.ml)): how often progress is written, and
  retention: a job that has ended, and a record the dispatcher cannot read, let go
  of and said to be, last of all that is said of it, and no longer listed or known
  from the end of its window; and one for a text kept past it, while an earlier
  one is open. No clock takes a job from its holder.
- **Restarts, the broker and the gateway** ([`restart.ml`](restart.ml)): the
  queue outlives its dispatcher, a job is still its holder's, and the next one
  announces how each job stands that has not ended, however many wait and
  whatever the broker's consumer was made to hold back. The dispatcher rides out
  its broker restarting, but not a change of credentials, and its gateway going
  away. A queue that is lost is not made again, and whoever names a job of it is
  told so.
- **Boot** ([`boot.ml`](boot.ml)): every refusal to start, in the table's
  words and its line, the health answer, given to `GET /health` alone and
  `404` with no body to anything else, and a clean stop.
- **Environment** ([`environment.ml`](environment.ml)): what each variable
  `definitions/tables/service_environment/variables.ml` lists for the
  dispatcher changes, and that a reply continues its request's trace.
- **Telemetry** ([`observability.ml`](observability.ml)): the `bus.recv` and
  `bus.emit` spans a job's frames make, the queue's size by every status the
  spec gives a job, and, last, everything exported held, in both directions,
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
