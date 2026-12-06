# The reader

Protocol's one reader of itself, in OCaml: the dune package
`xynolog-protocol`, from the repository's root `dune-project`. It holds
Protocol, written as OCaml values in [`../definitions`](../definitions),
to the rules a schema cannot state, types each table by a model derived
from its schema, and prints `specs/src` and the conformance corpus from
it. Every check of Protocol is the reader's, and Protocol's consumers read
Protocol through it rather than restating it: sdk's generator, and the conformance harness in
[`../conformance/ocaml`](../conformance/ocaml/README.md).

## The program

`xynolog-protocol` takes the repository's root:

| Command | What it does |
| --- | --- |
| `xynolog-protocol check ROOT` | Holds Protocol as `definitions/` writes it to every rule of `lib/`, every table through its schema's model; holds the conformance corpus and `contract/ARCHIVIST.md` to the spec; and refuses a JSON file of `specs/src` or of the corpus (`conformance/sdk`, `conformance/worker`) that the model does not place, one the printer writes that is not there, and one whose text is not what the printer writes. |
| `xynolog-protocol bundle ROOT` | Writes each OpenAPI document, as `definitions/` writes it, as one file: `specs/openapi.json` and `specs/archivist.openapi.json`. |
| `xynolog-protocol generate ROOT` | Writes each JSON file of `specs/src` and each case of the corpus as the printer writes it of `definitions/`, and prints each file's path. |

Each refusal is printed with its file and JSON pointer, and any refusal fails
the run. `make reader` runs `check`, `make bundle` runs `bundle`,
`make generate` runs `generate`, and `make validate` runs `check` and
`bundle`, in the OCaml toolchain's container.

## What is where

| Directory | Library | What it holds |
| --- | --- | --- |
| [`schema/`](schema/) | `xynolog-protocol.schema` | JSON Schema 2020-12 and OpenAPI 3.1 as Protocol writes them (`Schema`, `Openapi`), each with its encoder, `Schema` with its decoder, and what Protocol refuses of what a value written in OCaml can hold, the strict decoder every model is built on (`Decode`), a value held to a schema (`Validate`), a `pattern` read as ECMA-262 reads it (`Pattern`), where each file is placed by its kind, area and name (`Places`), and `Author`, Protocol written as OCaml values, each placed by its kind, area and name and lowered to what the reader reads of its file, and walked to find those refusals in every schema and reference a value holds (`Author.checking`). |
| [`lib/`](lib/) | `xynolog-protocol` | `Spec`, the model, lowered from what `Author` places, with what the model says that Protocol does not and what of `specs/src` is not where the model places it; `Tables`, every table's model, derived at build time; the rules a schema cannot state, one module each (`*_rules.ml`, `Reply_bounds`, `Offset_units`, `Client_surface`); `Corpus`, the conformance case files; `Bundle`; `Print`, each JSON file of `specs/src` and each corpus case printed from the model as its file's text; and `Repository`, where Protocol's files are and how a JSON value is spelled. |
| [`model/`](model/) | `xynolog-protocol.model` | `Model`, each table's model derived from its schema, given as a value, as data: its records, enums and variants, in the order they are written; and `Tables_ml`, which writes the models as OCaml. |
| [`derive/`](derive/) | | `derive.exe`, which writes `Model` as OCaml (`Tables_ml`), `Tables`, each model's types, encoders and stampers, and the decoders of the harness's models, which read its files, from `definitions/schemas/`' JSON Schemas as values: a dune rule in `lib/dune` runs it whenever one changes, so no derived model is committed. |
| [`index/`](index/) | | `index.exe`, which writes `definitions/`'s index from its files, each value listed by its kind, and `definitions/schemas/`' own, every JSON Schema: dune rules in `definitions/dune` and `definitions/schemas/dune` run it, so no index is committed. |
| [`bin/`](bin/) | | The `xynolog-protocol` program. |
| [`test/`](test/) | | The reader's own tests, among them a census that the model, as `definitions/` writes it, refuses itself changed, that the walk over the model gives each schema and reference where its file holds it (`walked`), that each file of `specs/src` and each corpus case is as the printer writes it (`unprinted`), and that what a value cannot be written without, or with, does not compile (`uncompiled.t`). |

## Reading Protocol from another repository

A consumer vendors its pinned Protocol and links the libraries:
`xynolog-protocol.schema` for the schema model alone, `xynolog-protocol`
for `Spec` and the tables' models, `xynolog-protocol.model` for each
table's model as data, which a generator writes as another language's
types, and `xynolog-protocol.definitions` for Protocol itself,
`Definitions.spec`, held to every rule of `lib/`. sdk's generator has the
submodule at `protocol/`, a link to it in `codegen/`, and
`(vendored_dirs protocol)` in `codegen/dune`. The checks of the checkout
itself, each file's text, the corpus and `contract/ARCHIVIST.md`, are
`check`'s alone.
