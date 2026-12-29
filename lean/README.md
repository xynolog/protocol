# Lean

What each event of the record changes, in [Lean](https://lean-lang.org), and what is proved of it. This
is where the rules are written. [`ARCHIVIST.md`](../contract/ARCHIVIST.md#what-each-event-changes) shows
them as they are here, so whoever reads Protocol, prints it or follows it needs no Lean.

## What is where

| Path | What it holds | Where it comes from |
| --- | --- | --- |
| `Xynolog/EventRules/` | A module for each kind of stream: its state, the keys of what the state lists, and the function | By hand |
| `Xynolog/Lists.lean`, `Xynolog/Words.lean` | What each list operation and each word of the rules does | By hand |
| `Xynolog/Json.lean` | What the types are made of, where Lean has no type of its own for it | By hand |
| `Xynolog/Proofs/` | What is so of every log, and what is not. A theorem that is not only a step to another has a sentence that says it | By hand |
| `Xynolog/Cases.lean` | The cases that `make generate` prints, and what the functions come to on each | By hand |
| `Check.lean` | What holds the types and the functions to those cases | By hand |
| `Breaks/` | The rules once more, with a switch at each place that could be otherwise | By hand; it reads the text of `Xynolog/`, so a rule that changes is broken as it is now |
| `WriteCases.lean` | What finds the ways to be wrong that no case notices, and writes a case for each | By hand |
| `../definitions/tables/archivist/lean_event_rule_cases.ml` | Those cases | `lake exe cases` writes it |
| `../specs/lean/Printed/` | The types of Protocol's schemas, of those that an event, or what a stream adds up to, reaches, each under its own name; and what the events of each kind of stream carry | `make generate` prints it, and git ignores it |
| `toolchain/` | Lean's image, which `make validate` runs in: the checksums of the release it installs, and the `NOTICE` it carries | |

A list's key and its order are its type's. So `v.texts.keepLast added` goes by the content a text is
of, and `k.entityTypes.keepFirst p.entityType` keeps dictionary order.

**The page takes these from here:**

- What a module of `EventRules/` has after the line that says the page shows it, as it is.
- The doc comment of each state, and the key of each `instance : Keyed`.
- Each paragraph of a doc comment that says what is written, in backticks, then a colon and what that is.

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
| The proofs | `lake build --wfail` |

To move to another Lean, change `lean-toolchain`, and give `toolchain/lean.sha256` that release's
checksums. The image's build refuses a release it has no checksum of. Then see that
`toolchain/NOTICE` still lists what the release bundles and its own `LICENSES` does not name.

A change to a rule is made here. The compiler then refuses the page, and prints the text it must have. A
rule that is new, or that does something new, needs a case in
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

Lean finds a case near those that are written, with an event more, less or otherwise. Where it finds none
it says which way to be wrong is left, and that needs a case by hand.

**The answers of those cases are the rules' own.** So they show an Archivist that differs from the rules,
and a rule that is wrong they don't. The cases by hand do.

### What is broken, one place at a time

- A member that a rule sets: it is left as it was, or in what is put together it is another, or absent.
- A comparison, a condition, and each side of an "and" or an "or": always so, and never so.
- A `guard`: gone.
- What a list is done with: `keepLast` for `keepFirst`, the end of the list for either, every one for the
  one that is changed, none left for one removed.
- The order of two things that are joined.
- `orNone` and `showText`: gone.

**Nothing holds these:**

- That `toolchain/NOTICE` lists every part of Lean's release that the release's own `LICENSES` leaves out.
- What bounds a value: a pattern, a length, a format. Its type is its shape alone. So Lean may write a case
  of an event that no one can record, and then the compiler refuses the table. And a member that its schema
  lets it have, and does not name, is dropped.
- That a state, an operation or a word is what the English beside it says, beyond what the cases and the
  proofs show. A proof is of the definitions here.
- That a case would notice a rule that is wrong in two places at once, or in a way that is none of those
  above.
