# Steward conformance suite

A black-box suite for the Steward. It starts the program that holds one, says
what the record has, and reads what the queue then has. It checks that against
[contract/STEWARD.md](../../../contract/STEWARD.md).

The suite imports nothing from a Steward. The program is `dispatcher` in the
run's [implementations file](../../README.md#implementation-manifest), since the
dispatcher's image runs both
([Where it runs](../../../contract/STEWARD.md#where-it-runs)). So each case meets
the queue as well, by [contract/JOBS.md](../../../contract/JOBS.md), which the
[dispatcher suite](../dispatcher/README.md) holds it to.

## The world around a Steward

It is the [dispatcher suite's](../dispatcher/README.md#the-world-around-a-dispatcher)
([harness/dispatcher_world.ml](../harness/dispatcher_world.ml)): the issuer, a
gateway, a fresh broker, and an Archivist that the harness stands in for. That one
answers the reads a Steward makes of the record from what a case says is in it, and
keeps what becomes of each job
([harness/record_standin.ml](../harness/record_standin.ml)): which resources
there are, what they show, which texts they have, and what their logs hold. A
case has the record's events told, or not, and has the Archivist or the broker
away.

Cases play people and workers. After every case the world empties the record and
cancels what is still pending.

What a rule lacks in a record, what is done about it, when a rule pauses, and the
id of a job are tables, which every Steward runs through its own code
([`rule_cases.ml`](../../../definitions/tables/steward/rule_cases.ml),
[`look_cases.ml`](../../../definitions/tables/steward/look_cases.ml),
[`pause_cases.ml`](../../../definitions/tables/steward/pause_cases.ml),
[`id_cases.ml`](../../../definitions/tables/steward/id_cases.ml)). The suite has
those of them that say something of the whole.

## What it checks

- **What it asks for** ([`texts.ml`](texts.ml)): the text of an upload, a copy, a
  file back from the archive and new bytes, for whom, under which id and in the
  rule's name; what it asks nothing for; that it asks again for bytes that come
  back and that nobody has read; that it waits for the job that made a PDF,
  unless that is asked to stop or a person has it, and for nobody else's; that it
  asks for nothing more while a person has the rule's own job; and that
  somebody's `mark` job then waits for the text and is handed out after it,
  though nobody asks again.
- **What becomes of it** ([`again.ml`](again.ml)): how a job ended that has the
  Steward ask again, and when, or not at all, by what the resource's log tells,
  one that is larger than a message among them, and by what the queue has.
- **When it looks** ([`looks.ml`](looks.ml)): what it finds with no event to tell
  it, at its start, by its clock, once its stream opens again and by a `mark` job
  that waits; that it asks for nothing the queue has a job for already, and reads
  nothing again and again; and what it does about what it could not read or ask
  for, when the list of the jobs is refused for good, and once the queue was lost.
- **When a rule pauses** ([`pause.ml`](pause.ml)): after how many failures; that
  it then asks for one text at each look, and for none beside one that is open;
  for what somebody's job wants all the same, if it is due; and what has it go
  on.
- **What it counts** ([`counts.ml`](counts.ml)): its gauge, by each outcome, and
  of what it could not read.

## Running it

The program is built in its owning repository and named in an implementation
manifest. `nats-server` must be on `PATH`. From the repository's root:

```bash
dune build --root conformance/ocaml
```

```bash
./conformance/ocaml/_build/default/bin/main.exe steward --implementations /absolute/path/to/implementations.json
```

The suite runs four workers unless `-j` says otherwise.
