# Lean

Four sets of rules, in [Lean](https://lean-lang.org), and what is proved of them. This is where they are
written, and a page shows each as it is here, so whoever reads Protocol, prints it or follows it needs no
Lean:

- what each event of the record changes ([`ARCHIVIST.md`](../contract/ARCHIVIST.md#what-each-event-changes));
- which commands about a conversation the Archivist records, and why it refuses the others
  ([`ARCHIVIST.md`](../contract/ARCHIVIST.md#what-is-recorded-and-what-is-refused)). No other command is here,
  and no upload;
- what becomes of a request to the launcher's control API, and of its operation
  ([`LAUNCHER-CONTROL.md`](../contract/LAUNCHER-CONTROL.md#requests-and-turns)). What a method does, and what
  is said when it fails, are not here;
- what the Steward asks for ([`STEWARD.md`](../contract/STEWARD.md#the-rules)). When it looks, when a rule
  pauses, and what a job's id is are not here.

**`Xynolog/Merged/` is apart from these, and not normative.** It gives one order for a log that more than
one copy of a knowledge base wrote to, once they are merged with every line of each kept. `ARCHIVIST.md` takes
a stream's events by their sequence numbers, and does not say what order such a log has. No page shows this
one, and no Archivist goes by it.

## What is where

| Path | What it holds | Where it comes from |
| --- | --- | --- |
| `Xynolog/EventRules/` | A module for each kind of stream: its state, the keys of what the state lists, and the function | By hand |
| `Xynolog/Accepts/` | A module for each kind of stream whose commands are here: what each command needs and what is recorded of it, and `Cases.lean`, which puts the cases to them | By hand |
| `Xynolog/Transport.lean` | What is asked, and by whom, however it was carried | By hand |
| `Xynolog/Lists.lean`, `Xynolog/Words.lean` | What each list operation and each word of the rules does | By hand |
| `Xynolog/Steward/` | The Steward's words and its rules, how a rule and a definition are read as data, and what is lacking by them | By hand |
| `Xynolog/Control/` | What is said of a request, what becomes of its operation, and `Cases.lean`, which puts the sequences to them | By hand |
| `Xynolog/Json.lean` | What the types are made of, where Lean has no type of its own for it | By hand |
| `Xynolog/Proofs/` | What is so of every log, and what is not; of the Steward's rules; and of a launcher after any steps. A theorem that is not only a step to another has a sentence that says it | By hand |
| `Xynolog/Cases.lean` | The cases that `make generate` prints, and what the functions come to on each | By hand |
| `Xynolog/Merged/` | The one order of a log that more than one copy wrote to. What is so of it is in `Proofs/Merged/` | By hand |
| `Check.lean` | What holds the types and the functions to those cases | By hand |
| `Breaks/` | The rules once more, with a switch at each place that could be otherwise | By hand; it reads the text of `Xynolog/`, so a rule that changes is broken as it is now |
| `WriteCases.lean`, `WriteAskCases.lean` | What finds the ways to be wrong that no case notices, and writes a case for each: of the event rules, and of what is accepted | By hand |
| `../definitions/tables/archivist/lean_event_rule_cases.ml` | Those cases of the event rules | `lake exe cases` writes it |
| `../definitions/tables/archivist/lean_ask_cases.ml` | Those of what is accepted | `lake exe asks` writes it |
| `WriteSequenceCases.lean` | The same of the control API's steps, and of its sequences | By hand |
| `../definitions/tables/control/lean_sequence_cases.ml` | Those sequences | `lake exe sequences` writes it |
| `WriteRules.lean` | What writes the Steward's rules, and the definitions of their words, as data | By hand |
| `../definitions/tables/steward/rules.ml` | Those rules and definitions | `lake exe rules` writes it |
| `../specs/lean/Printed/` | The types of Protocol's schemas, of those that an event, what a stream adds up to, or a command here reaches, each under its own name; what the events of each kind of stream carry; the commands here, and why each may be refused; the control API's methods, and what can happen in a sequence; and what the Steward's rules and their cases are made of | `make generate` prints it, and git ignores it |
| `toolchain/` | Lean's image, which `make validate` runs in: the checksums of the release it installs, and the `NOTICE` it carries | |

A list's key and its order are its type's. So `v.texts.keepLast added` goes by the content a text is
of, and `k.entityTypes.keepFirst p.entityType` keeps dictionary order.

**A rule of the Steward's is written once,** as an implication. `implication%` reads its parts off it, and
each rule in `rules` carries a proof that what was read says what is written.

**So is a word that is defined,** as an `inductive` whose constructors are the ways for it to be so.
`definition%` reads those off it, and `definitions_read` proves the same of each. A fact is a `def`, which no
table has as data: a Steward has code for it.

**`ARCHIVIST.md` takes these from here:**

- What a module of `EventRules/` or `Accepts/` has after each line that says the page shows it, as it is.
- The doc comment of each `structure` there and in `Transport.lean`, and the key of each `instance : Keyed`.
- Each paragraph of a doc comment that says what is written, in backticks, then a colon and what that is.
- The doc comment of each theorem that begins in bold, in the modules of `Proofs/` that
  [`shown_rules.ml`](../compiler/lib/shown_rules.ml) names: for what is so of every log, and for what is accepted.

**`LAUNCHER-CONTROL.md` takes these from here:**

- What `Control/Calls.lean` and `Control/Turns.lean` have after the line that says the page shows it, as it is.
- The doc comment of each theorem of `Proofs/Control/Turns.lean` that begins in bold, with its name.

**`STEWARD.md` takes from here** what each word says, which is such a paragraph too, and each rule and each
definition, by way of `rules.ml`.

[`lean_types.ml`](../compiler/lib/lean_types.ml) says which type a schema has. A value that it has none
for is `Raw`, its JSON: an annotation's `target`, for one, and what a call's `arguments` are. A
`ResourceDescriptor` has its `representations` and its `entityTypes` as lists that are always there,
though its schema lets each be absent, since a resource's state begins with them.

These say what a rule leaves to its reader:

- `Option.display` and `Option.anchoredText`: `.display`, where `rel` may be absent.
- How a run ends (`RunEnd`) is one of its states (`ConversationRunState`).
- A call as it is sent (`ToolCall`) is a call with no result yet (`ToolCallMade`).

## Run it

`make validate` runs all of it, last, in an image with the Lean that `lean-toolchain` names. With that
Lean on your own machine, from the repository's root:

```sh
make generate
cd lean
lake build --wfail
lake exe check ../specs/src
lake exe cases ../specs/src
lake exe asks ../specs/src
lake exe sequences ../specs/src
```

`lake build` checks every proof, and `--wfail` refuses one with a gap in it.

## What holds it

`make validate` holds each of these, and CI runs it:

| What | Held by |
| --- | --- |
| The page shows what is here, and nothing else in Lean's notation | `xynolog-protocol check` |
| Every recorded event has a rule, and a rule reads and sets only what its types have | `lake build` |
| Each state has what its schemas have, a member that may be absent too | `lake build`, of `Check.lean` |
| Each event of the cases is the same once it is read as its type and written again | `lake exe check` |
| The functions come to what `archivist/event-rule-cases` and `archivist/example-cases` say, whose cases are written by hand | `lake exe check` |
| So do a conversation's title, what its agents are called, and the storage-uri entries | `lake exe check` |
| `agent` says what `principals/kind-cases` say | `lake exe check` |
| Wherever one place of a rule, an operation or a word is otherwise, a case comes to something else, or `unseen` in `WriteCases.lean` says why no log can | `lake exe cases` |
| `archivist/lean-event-rule-cases` is what Lean writes | `lake exe cases` |
| `accept` comes to what `archivist/ask-cases` says, whose cases are written by hand | `lake exe check` |
| Every command here has a case of each refusal it may have | `xynolog-protocol check` |
| Wherever one place of `accept`, of a rule it goes by or of a word of those is otherwise, a case comes to something else, or `unseen` in `WriteAskCases.lean` says why none can | `lake exe asks` |
| `archivist/lean-ask-cases` is what Lean writes | `lake exe asks` |
| What is seen of each step is what `control/sequence-cases` says, whose cases are written by hand | `lake exe check` |
| Wherever one place of a step is otherwise, a sequence comes to something else or can't happen, or `unseen` in `WriteSequenceCases.lean` says why none can | `lake exe sequences` |
| `control/lean-sequence-cases` is what Lean writes | `lake exe sequences` |
| `STEWARD.md` says of each word what is said here, and `steward/words` of each fact | `xynolog-protocol check` |
| `steward/rules` is what Lean writes, and each rule and each definition there says what is written here | `lake exe check`, `lake build` |
| Each of those rules is about one resource and what it holds, and so is each definition | `lake exe check` |
| By those rules, what is lacking is what `steward/rule-cases` says, and where a type's text comes from is what `media-types/cases` says | `lake exe check` |
| Wherever one place of a fact, or one part of a rule or of a definition, is otherwise, one of those cases comes to something else, or `unseen` in `Breaks/Steward.lean` says why no record can | `lake exe cases` |
| The proofs | `lake build --wfail` |

To move to another Lean, change `lean-toolchain`, and give `toolchain/lean.sha256` that release's
checksums. The image's build refuses a release it has no checksum of. Then see that
`toolchain/NOTICE` still lists what the release bundles and its own `LICENSES` does not name.

**A change to what the Steward asks for** is made in `Xynolog/Steward/Rules.lean`, or in `Words.lean` where a
word is to say something else. Then write its table again, from `lean/`, and give the page what the compiler
prints:

```sh
lake exe rules > rules.ml
mv rules.ml ../definitions/tables/steward/rules.ml
```

**A change to what an event does** is made here. The compiler then refuses the page, and prints the text it
must have. A rule that is new, or that does something new, needs a case in
[`event_rule_cases.ml`](../definitions/tables/archivist/event_rule_cases.ml), whose answer is written by
hand. A change to a schema needs nothing here, unless a rule or a proof no longer holds of it.

**Then have Lean write its cases again,** from `lean/`, after `make generate`:

```sh
lake exe cases ../specs/src write > cases.ml
mv cases.ml ../definitions/tables/archivist/lean_event_rule_cases.ml
```

`dune build @fmt --auto-promote` lays it out. What changed in it is what the new rule does, so read it.
Where a schema has changed, so that the compiler refuses the old table and prints nothing, first leave the
table one case that the compiler takes.

**A change to what is accepted** is made in `Xynolog/Accepts/`. It goes the same way, with
[`ask_cases.ml`](../definitions/tables/archivist/ask_cases.ml) for the cases by hand, and `asks` and
`lean_ask_cases.ml` for `cases` and `lean_event_rule_cases.ml`.

**A change to what becomes of a request** is made in `Xynolog/Control/`. It goes the same way, with
[`sequence_cases.ml`](../definitions/tables/control/sequence_cases.ml) for the cases by hand, and `sequences`
and `lean_sequence_cases.ml` for `cases` and `lean_event_rule_cases.ml`.

Lean finds a case near those that are written, with an event more, less or otherwise. Where it finds none
it says which way to be wrong is left, and that needs a case by hand.

**The answers of those cases are the rules' own.** So they show an Archivist that differs from the rules,
and a rule that is wrong they don't. The cases by hand do.

### What is broken, one place at a time

- A member that a rule sets: it is left as it was, or in what is put together it is another, or absent.
- A comparison, a condition, and each side of an "and" or an "or": always so, and never so.
- A `guard`, and what a command needs: gone.
- Two things that a command needs, one after the other: the second looked at first.
- What fills a refusal: another.
- What a list is done with: `keepLast` for `keepFirst`, the end of the list for either, every one for the
  one that is changed, none left for one removed.
- The order of two things that are joined.
- `orNone` and `showText`: gone.
- A part of a rule of the Steward's, or of a definition: gone, or denied where it isn't, and not where it is.
  A way for a word to be so: gone.

**Nothing holds these:**

- That `toolchain/NOTICE` lists every part of Lean's release that the release's own `LICENSES` leaves out.
- What bounds a value: a pattern, a length, a format. Its type is its shape alone. So Lean may write a case
  of an event that no one can record, and then the compiler refuses the table. And a member that its schema
  lets it have, and does not name, is dropped.
- That `5` and `5.0` are one number in a call's arguments: a table has each number written in one way. The
  conformance suite sends one written otherwise.
- That a real Archivist looks at what a command needs in the order here, beyond what the cases show.
- What a launcher does when two things happen at once: a sequence waits for all that comes of a step before
  the next. The launcher has tests of its own for that.
- That a state, an operation or a word, the Steward's too, is what the English beside it says, beyond what
  the cases and the proofs show. A proof is of the definitions here.
- That a log's events are numbered as `Numbered` in `Proofs/Numbers.lean` says, beyond where the conformance
  suite looks: after a stop, after a crash, and after a line that can't be read.
- That a case would notice a rule that is wrong in two places at once, or in a way that is none of those
  above.
- That anything puts a log in the order that `Xynolog/Merged/` says: no case asks for it.
