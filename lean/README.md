# Lean

The event rules of [`ARCHIVIST.md`](../contract/ARCHIVIST.md#what-each-event-changes), given to
[Lean](https://lean-lang.org), and what is proved of them. The page and
[`definitions/`](../definitions/) are what an implementation follows. Nothing here is normative, and
whoever reads Protocol or prints it needs no Lean.

## What is where

| Path | What it holds | Where it comes from |
| --- | --- | --- |
| `../specs/lean/Printed/` | Every type: Protocol's schemas, of those the rules reach, each under its own name; and for each kind of stream its state, what its events carry, and the key and order of its lists | `make generate` prints it, and git ignores it |
| `Xynolog/EventRules/` | A module for each kind of stream, with its function | The function is the compiler's text. What it needs beside it is by hand |
| `Xynolog/Lists.lean`, `Xynolog/Words.lean` | What each list operation and each word of the rules does | By hand, from the page |
| `Xynolog/Proofs/` | What is so of every log, and what is not. A theorem that is not only a step to another has a sentence that says it | |
| `Check.lean` | What holds the types and the functions to the cases that `make generate` prints | |
| `toolchain/` | Lean's image, which `make validate` runs in: the checksums of the release it installs, and the `NOTICE` it carries | |
| `Xynolog/Json.lean` | What the types are made of, where Lean has no type of its own for it | By hand |

A list's key and its order are its type's. So `v.texts.keepLast added` goes by the content a text is
of, and `k.entityTypes.keepFirst p.entityType` keeps dictionary order, as the page's table of lists
says.

[`lean_types.ml`](../compiler/lib/lean_types.ml) says which type a schema has. A value that it has none
for is `Raw`, its JSON: an annotation's `target`, for one, and what a call's `arguments` are.

These definitions say what the printed text leaves to its reader, so that Lean takes it unchanged:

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
```

`lake build` checks every proof, and `--wfail` refuses one with a gap in it.

## What holds it

`make validate` holds each of these, and CI runs it:

| What | Held by |
| --- | --- |
| Each function is the one the page shows | `xynolog-protocol check` |
| Each type is its schema's, but that a state has each of the rules' lists as a list, always there | The compiler prints it so |
| Each event of the cases is the same once it is read as its type and written again | `lake exe check` |
| The functions come to what `archivist/event-rule-cases` and `archivist/example-cases` say | `lake exe check` |
| The proofs | `lake build --wfail` |

To move to another Lean, change `lean-toolchain`, and give `toolchain/lean.sha256` that release's
checksums. The image's build refuses a release it has no checksum of. Then see that
`toolchain/NOTICE` still lists what the release bundles and its own `LICENSES` does not name.

A change to a rule is made in
[`event_rules.ml`](../definitions/tables/archivist/event_rules.ml). The compiler then refuses the
page and the module here, and prints the text each must have. A change to a schema needs nothing here,
unless a rule or a proof no longer holds of it.

**Nothing holds these:**

- That `toolchain/NOTICE` lists every part of Lean's release that the release's own `LICENSES` leaves out.
- What bounds a value: a pattern, a length, a format. Its type is its shape alone. And a member that
  its schema lets it have, and does not name, is dropped.
- That an operation or a word does what the page's English says, beyond what the cases and the
  proofs show. A proof is of the definitions here.
