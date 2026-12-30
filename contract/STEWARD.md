# Steward

What the Steward does. It holds the record to its rules: a rule says what must hold of each resource, and
where it doesn't, the Steward asks the queue for the job that makes it so. It hears of what happens, as
every follower of the record does, and turns what is lacking into a command. It makes nothing itself, and
hands nothing out: the queue is the [dispatcher](./JOBS.md)'s, and the work is a worker's. What the record
is, and what the Archivist answers, is [ARCHIVIST.md](./ARCHIVIST.md); what the bus carries is
[EVENT-BUS.md](./EVENT-BUS.md).

A Steward written in another language does what is written here. If the code deviates from it, the code is
wrong, or this document is wrong and is corrected deliberately. There is no third option.

**How this document is held.** Each rule ends with *Held by* and what fails when a Steward breaks it.
`steward/<case>` is the file `<case>.ml` of the steward conformance suite
([`conformance/ocaml/steward`](../conformance/ocaml/steward/README.md)), which starts the program that
holds a Steward behind a real gateway and a real broker, says what the record has, and reads what the queue
then has. A path names a table, which every Steward runs through its own code, with neither a record nor a
queue behind it.

## Where it runs

**The Steward and the dispatcher are two parts of one program, and neither knows of the other.** The
dispatcher's image runs that program. The Steward has a stream of its own and sends its own requests, so it
reaches the queue by the bus alone, as any client does. Nothing passes between the two in memory, and
neither calls the other. So a Steward can become a program of its own with no change here. While they are
one program, what ends the one ends both.

It signs in with the service account that program has, so what it sends is a service's. No event says who
carried an ask: the record names whom a job is for, and the rule.

**It keeps nothing.** What it does follows from what the record holds, what the queue has and what the
record's log tells, each time it looks. A Steward that starts has nothing to recover, and two of them would
ask for nothing twice, since [the id says what is asked for](#the-id-of-a-job).

**It reads the program's document,** a
[`DispatcherConfig`](../definitions/schemas/dispatcher/dispatcher_config.ml), and two members of its
`timing`: `askAgainMs`, how soon it asks again for what it could not read or ask for, and `retentionSweepMs`,
how often it looks at everything.

## The rules

**A rule is an implication, and the job that makes its conclusion so.** The rules are built in, and
[`lean/Xynolog/Steward/Rules.lean`](../lean/Xynolog/Steward/Rules.lean) states them. There is one:

```lean
def resourceText : Prop :=
  ∀ r c, resource r ∧ ¬ archived r ∧ content r c ∧ textual c → text r c
```

```
resource-text
  make   yield(anchored-text, r, c)
  for    creator(r)
  retry  3 per 1d
```

The implication is as Lean has it. Beside it, under the rule's name, is what is no logic. Lean writes both as
[`definitions/tables/steward/rules.ml`](../definitions/tables/steward/rules.ml), and with them what
[the words that are defined](#the-words) say. That is what a Steward carries out. They are printed here from
that table, and a page that shows one otherwise, or one there is not, is refused.

| Part | What it says |
|---|---|
| the name, above `make` | what each job it asks for carries as its `rule` ([`JobRule`](../definitions/schemas/components/schemas/job_rule.ml)) |
| after `∀` | the rule's variables |
| left of `→` | which cases it is about: each way to give the variables values that makes all of it so. The order of the parts says nothing |
| right of `→` | what must then be so |
| `make` | the job that makes it so, where it isn't |
| `for` | whom that job is for |
| `retry` | how many of its jobs for one thing may [end for a passing reason](#what-it-does-about-what-is-lacking), and how long after each it is asked for again |

**A case is lacking where the left side is so and the right side isn't.** Every variable is in a part of the
left side that isn't denied, so a rule is always about something the record has, and what it asks for is
always known. The compiler refuses a rule of which that isn't so, one whose conclusion is made of no fact
that its job brings about, and one that gives a word what it doesn't take. Lean refuses one that is not about
what a resource holds. It works out what a record lacks by a rule, and has a proof that it lacks nothing
exactly when the rule holds of it ([`Proofs/Steward.lean`](../lean/Xynolog/Proofs/Steward.lean)).

**A rule is whole, and knows of no other.** The Steward carries out what a rule says and knows none by its
name. Each has its own jobs, its own count of what failed, and its own [pause](#when-a-rule-pauses). Two
that ask for one thing would each have a job for it, and the second would wait for the first's.

[`definitions/tables/steward/rule_cases.ml`](../definitions/tables/steward/rule_cases.ml) has the jobs a
record lacks, case by case, by the rule above and by a second one beside it, which is nobody's. Two of that
one's words are defined there and nowhere else. So a Steward that has the rule above in its code, or what
`textual` and `text` say, and goes by no table, fails.

### The words

**A word is a fact, or it is defined.** A fact is what a Steward reads, of the record or of the registry of
media types, so each is code of its own. These are all there are:

| Fact | Is so when | Made so by |
|---|---|---|
| `resource r` | the record has the resource `r` | |
| `archived r` | `r` is archived | |
| `content r c` | `c` is what `r`'s display holds now. A resource with no display has none | |
| `decoded c` | a file of `c`'s media type is its own text: its `textSource` in `definitions/tables/media_types/registry.ml` is `decode`, or it is a `text/` type that has no row there | |
| `derived c` | the text of a file of `c`'s media type has to be read out of it: its `textSource` there is `derived` | |
| `anchored r c` | `r` has an anchored text whose `contentChecksum` is `c`'s, whoever added it and with whatever it was read. A decline is one: it says why there are no words | `yield(anchored-text, r, c)` |

What each says is stated once, in [`lean/Xynolog/Steward/Words.lean`](../lean/Xynolog/Steward/Words.lean), and
[`definitions/tables/steward/words.ml`](../definitions/tables/steward/words.ml) has what it takes and what
makes it so.

**Any other word is defined, and is no code.** Its definition is each way for it to be so, and nothing else
makes it so. A way is an implication, as a rule is. These are defined:

```lean
inductive textual : Content → Prop
  | own : ∀ c, decoded c → textual c
  | read : ∀ c, derived c → textual c
```

```lean
inductive text : String → Content → Prop
  | own : ∀ r c, content r c ∧ decoded c → text r c
  | read : ∀ r c, derived c ∧ anchored r c → text r c
```

| Defined word | Is so when |
|---|---|
| `textual c` | a file of `c`'s media type has a text |
| `text r c` | `r` has the text of `c`: `c` is what it holds and is its own text, or has been read |

- A definition comes with the rules, in the same table, and a Steward carries it out as it does a rule. So a
  new rule, and a new definition, is no code. A new fact is a change of this protocol, with its cases.
- It is made of facts, and of words that are defined before it. So none is made of itself, and whether a word
  is so is always found.
- Each way is of the word's own variables and of no other, and each of these is in a part of it that isn't
  denied. What a definition calls them is its own: where a rule says `text x b`, `x` is what is called `r` above.

The compiler refuses a definition of which any of this isn't so.

`creator(r)` is whoever is behind `r`: the `creator` of the first event of its log, its `yield:created` or
its `yield:cloned`.

**A content is what a file holds:** its bytes, by their checksum, and the media type they are read as. That is
taken without its parameters and in lower case, since the record has it as it was given:
`application/pdf; version=1.7` is a PDF's. What says where a type's text comes from is
[the registry of media types](../definitions/tables/media_types/registry.ml), and what an anchored text is,
[ARCHIVIST.md](ARCHIVIST.md#the-http-surface).

### The job it asks for

**The Steward asks with [`job:ask`](./JOBS.md#jobask),** which only a service may send. It says the id the
job is to have, whom it is for, the rule, and the job as a `job:create` would. For
`yield(anchored-text, r, c)` that is a `yield` job of `r`'s id, whose params are `yields`, `anchored-text`,
and `mediaType`, `c`'s. It doesn't say which bytes `c` is: a worker reads what the display has when it begins,
and its result names the content that was ([W10](WORKER-SERVICE.md#giving-a-resource-its-text)). It states no
`replaces`, since it is asked for where `c` has no text.

**What an agent or a rule goes on to do for somebody's resource is done in that person's name.** The job is
for `creator(r)`, and its `rule` says that they did not ask for it. Both are on the job's record, on its
`job:assigned` and on its `job:cancelled`, so the resource's log keeps them.

An ask that isn't answered with the job is sent again after `askAgainMs`, if the thing is lacking still. So a
queue that is away is asked once it is back.

*Held by `steward/texts`, `definitions/tables/steward/rule_cases.ml`.*

## When it looks

**It acts on what is so, and never on having seen something happen.** It *looks at a resource*: it finds
what that resource lacks by each rule, and does [what is to be done](#what-it-does-about-what-is-lacking)
about it. An event is a reason to look at the resource it names, and nothing it says is acted on. So a
resource that was uploaded, copied, brought in by git, taken out of the archive, or there before there was
such a rule is one case.

| It looks | When |
|---|---|
| at one resource | when an event of its log comes that [`definitions/tables/steward/followed.ml`](../definitions/tables/steward/followed.ml) names; when a job that it [waited for](#what-it-does-about-what-is-lacking) is open no longer; and when a `mark` job on it comes to be `pending`, since that job is about to want the text |
| at every resource | when its stream has opened, the first time and each time after; every `retentionSweepMs`, for what it was never told of; and when a rule [goes on](#when-a-rule-pauses) |

**A look at everything** reads the list of the resources, 200 at a time, and the log of no resource but one
that lacks something. It asks for what the oldest resource lacks first, so that the newest resource has the
newest job, which is [handed out first](./JOBS.md#in-what-order). A job is as old as its admission, and the
queue takes two asks in any order, so each is answered, or given up on, before the next is sent.

**It holds every job the queue has,** as [Following every job](./JOBS.md#following-every-job) has any client
do: it lists them once its stream has opened, and is told of each change by `job:announce`. It learns of the
end of a job there, and not from the event the record keeps of it, which can come before the queue has
written the end. Until the list is whole it asks for nothing.

**When that list fails in a way that asking again would not mend, it is idle,** and logs
[that it is](#what-it-logs-and-counts). It lists again when any client would, and at its next look at
everything as well, whichever comes first.

**The reads** of the record are requests to the Archivist over the bus: `browse:resources-requested`,
`browse:resource-requested` and `browse:events-requested`. What could not be read is read again after
`askAgainMs`, and until then nothing is asked for on a guess. It asks nobody again and again: between two looks at
everything it reads a resource only when it was told of it. A text that is due is asked for at the next of
those looks.

**It never reads a log whole.** Every annotation is an event of its resource's log, and
[an answer larger than a bus message is not sent](./ARCHIVIST.md#commands), however often it is asked for.
So `browse:events-requested` states what it is after, and each is asked for only where it is wanted:

| It wants | Where | It asks for |
|---|---|---|
| whoever is behind the resource, and the job that made it | the resource lacks something | the first event, by a `limit` of 1 |
| what became of a job of the rule's | the queue does not have it | the events of one `type`, a read for each: `job:assigned`, `job:completed`, `job:failed`, `job:cancelled` |

Which of two came first is in their `metadata.sequenceNumber`. A resource that had many thousands of jobs can
have too many events of one type as well. That is then a read that failed, which
[is logged and counted](#what-it-logs-and-counts).

**What it acts on is no older than what it has heard.** What it read of a resource before the last event it
heard of it, or before a job it waited for was open no longer, is read again first. A look at everything
goes through many, and a text can come while it does.

*Held by `steward/texts`, `steward/looks`, `steward/again`.*

## What it does about what is lacking

The first of these that holds of a case says what the Steward does:

1. **The left side of the rule isn't so, or the right side is.** Nothing.
2. **The job that made the resource is open,** the one its `yield:created` cites in `jobId`, and the display
   has the bytes that event says: a worker that makes a resource gives it its text
   ([WORKER-SERVICE.md](WORKER-SERVICE.md#giving-a-resource-its-text)). A job is open as
   [the queue takes it](./JOBS.md#what-a-claim-passes-over): `pending`, or `running` in the hands of a worker,
   asked of nobody by name, and not asked to stop. The Steward waits for that job, and looks again once it is
   open no longer: when it has ended, however it ended, was asked to stop, or was taken by its id.
3. **The rule's own jobs for it say.** The Steward goes through those, by [their ids](#the-id-of-a-job), from
   number 1 up. How one stands is as the queue has it, or, where the queue has it no longer, as the
   resource's log tells:

   | That job | Then |
   |---|---|
   | nothing is known of it | it is asked for |
   | is `pending` or `running`, whoever has it, and was not asked to stop | the Steward waits for it, as for the one above: the text has been asked for |
   | completed, and its result names another content | the next number, at once. The display had that content when whoever had the job looked, so nobody has read this one |
   | failed as `transient`, or with no class; or completed, and its result names no content | the next number, once the `everyMs` of the rule's `retry` has passed since it ended. After `count` such jobs the text is not asked for again, for these bytes. A result names none where the worker found none to read, as where somebody changed the file by hand and nobody has recorded it |
   | completed otherwise, and left no text; was cancelled, or was asked to stop; or failed as `deterministic` or `withheld` | the text is not asked for again, for these bytes |
   | somebody had it, the log has no last end of it, and the queue does not have it | the next number, at once. The queue was lost while they had the job, or before it was given out again. This is not counted |

**A job that completed counts for the content its result names,** its `contentChecksum`. One that failed names
none, and counts for the one it was asked for.

**What somebody else asks for doesn't count.** Their job for the resource's text says nothing of which bytes it
will read, so the Steward asks all the same. Of two such jobs, the one that comes second finds the text there.

One that was asked to stop counts as cancelled, since whoever has it may never end it, and
[nobody is given it](./JOBS.md#cancellation) after that.

A job that was still waiting when the queue was lost is one nothing is known of, and is asked for again under
the same id. New bytes are a new thing: a job that was asked for the bytes before them is not waited for, and
what became of it says nothing of these. Bytes that the display had before, and has again, have the text they
had. Where they have none, what was asked for them goes on from where it was.

Whoever wants a text that a rule has given up on asks for it themselves, with a `job:create`.

[`definitions/tables/steward/look_cases.ml`](../definitions/tables/steward/look_cases.ml) has each of these,
case by case, by the rule for texts and by [the one that is nobody's](#the-rules), whose numbers are others.
*Held by `steward/texts`, `steward/again`.*

### The id of a job

**The id is derived from what is asked for:** the rule, the values of the variables its job is of, here the
resource's id and the checksum of its display's bytes, and the number, `1` for the first time. How is in
[`definitions/tables/steward/id_cases.ml`](../definitions/tables/steward/id_cases.ml), with cases. So:

- two asks for one thing meet in the queue, which [creates nothing](./JOBS.md#jobask) for an id it has. A
  Steward that stopped as it asked asks for nothing twice;
- once the queue has let go of a job, the resource's log still says how the job of that id ended;
- no event says what it was asked for, or needs to.

A job somebody asks for has [an id of another kind](./JOBS.md#jobcreate), so the two never meet.

## When a rule pauses

**A rule pauses while the last `pauseAfterCount` of its jobs to end all failed for a passing reason,** as
`transient` or with no class, of whatever things. That is told from the jobs the queue has, by their
`completedAt`. One that was cancelled is passed over: it says nothing of the worker. So a Steward that
starts while a worker is broken finds the rule pausing.

**While it pauses, the Steward asks for one thing by it at each look at everything,** what the newest
resource lacks of all that is due, and for none while one of the rule's jobs is open. So a worker that is
broken does not use up what may be tried of every resource in an afternoon. What is not asked for counts as
too soon.

**One thing is asked for all the same: what a job somebody asked for wants.** Where a `mark` job without a
`rule` is `pending` on the resource, its text is asked for as though the rule did not pause: at once if it
is due, and not before. What failed an hour ago waits out its `everyMs`.

**The rule goes on when one of its jobs ends in any other way,** as completed, or as failed for what the
worker found: the worker works. The Steward then looks at everything. It goes on too once the queue
[lets go](./JOBS.md#periodic-work) of so many of those that failed that fewer than `pauseAfterCount` are left, as
when no worker took a job for a day: nothing then says that one is broken.

**Each rule pauses by itself.** One whose jobs all fail has no other ask for less.
[`definitions/tables/steward/pause_cases.ml`](../definitions/tables/steward/pause_cases.ml) has how much each
of two rules asks for, by the jobs of both in one queue, and of people beside them.

The jobs that were asked for before the rule paused are in the queue, which knows of no pause and hands them
out. So when a worker breaks while many wait, each of those can lose one of what it may be tried.

*Held by `steward/pause`.*

## What it logs, and counts

One line for each job it asks for, `A job asked for by a rule`, with the rule, the resource, the job's id and
number, and how the job before it ended, where there was one. One for each thing it will not ask for again,
`A rule has given up`, with the job that was the last. One when a rule pauses, `A rule pauses`, and one when it
goes on, `A rule goes on`. One each time the list of the jobs fails so, `The Steward is idle`, with its
channel and what the failure said. And one when a read fails, `A read of the record failed`, with its
channel, the resource where it is of one, and what the failure said: once, however often it is made again,
until that read is answered.

Its gauge `xynolog.steward.resources` counts the resources that lack what a rule says must hold, by what it
does about each. One of which it could not read whether it does is counted as `unread`, by each rule that
wanted to know. It says `0` where there is none
([`definitions/tables/service_telemetry/telemetry.ml`](../definitions/tables/service_telemetry/telemetry.ml)).

*Held by `steward/texts`, `steward/pause`, `steward/counts`.*
