# The reader

Protocol's one reader of itself, in OCaml: the dune package
`xynolog-protocol`, from the repository's root `dune-project`. It reads
`specs/src` into a model that refuses what it does not know, decodes each
table through a model derived from its schema, and holds the specs to the
rules a schema cannot state. Every check of the specs is the reader's, and
Protocol's consumers read Protocol through it rather than restating
it: sdk's generator, and the conformance harness in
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
| [`schema/`](schema/) | `xynolog-protocol.schema` | JSON Schema 2020-12 and OpenAPI 3.1 as Protocol writes them (`Schema`, `Openapi`), each with its decoder and encoder and what Protocol refuses of what the decoder admits, which a value written in OCaml can hold too, the strict decoder every model is built on (`Decode`), a value held to a schema (`Validate`), a `pattern` read as ECMA-262 reads it (`Pattern`), where each file is placed by its kind, area and name (`Places`), and `Author`, Protocol written as OCaml values, each placed by its kind, area and name and lowered to what the reader reads of its file, and walked to find those refusals in every schema and reference a value holds (`Author.checking`). |
| [`lib/`](lib/) | `xynolog-protocol` | `Spec`, the whole of `specs/src` read into the model, or lowered from what `Author` places, with what the model says that Protocol does not and what of `specs/src` is not where the model places it; `Tables`, every table's model, derived at build time; the rules a schema cannot state, one module each (`*_rules.ml`, `Reply_bounds`, `Offset_units`, `Client_surface`); `Corpus`, the conformance case files; `Bundle`; `Print`, each JSON file of `specs/src` and each corpus case printed from the model as its file's text; and `Repository`, where Protocol's files are and how a JSON value is spelled. |
| [`model/`](model/) | `xynolog-protocol.model` | `Model`, each table's model derived from its schema, read from its file or given as a value, as data: its records, enums and variants, in the order they are written; and `Tables_ml`, which writes the models as OCaml. |
| [`derive/`](derive/) | | `derive.exe`, which writes `Model` as OCaml (`Tables_ml`), `Tables`, each model's types, decoders, encoders and stampers, from `definitions/schemas/`' JSON Schemas as values: a dune rule in `lib/dune` runs it whenever one changes, so no derived model is committed. |
| [`convert/`](convert/) | | `convert.exe`, which writes `definitions/` from what the reader reads of `specs/src` and the corpus: each file a module of values written with `Author`, each reference written to the value it names. |
| [`index/`](index/) | | `index.exe`, which writes `definitions/`'s index from its files, each value listed by its kind, and `definitions/schemas/`' own, every JSON Schema: dune rules in `definitions/dune` and `definitions/schemas/dune` run it, so no index is committed. |
| [`bin/`](bin/) | | The `xynolog-protocol` program. |
| [`test/`](test/) | | The reader's own tests, among them a census that the model, as `definitions/` writes it, refuses itself changed, and the reader copies of `specs/src` changed, that the walk over the model gives each schema and reference where its file holds it (`walked`), and in `test/authored/` files of Protocol written with `Author` and built in stages: their schemas, then the models derived from them, then their rows; and that what `definitions/` writes is what the reader reads (`defined`). |

## Reading Protocol from another repository

A consumer vendors its pinned Protocol and links the libraries:
`xynolog-protocol.schema` for the schema model alone, `xynolog-protocol`
for `Spec` and the tables' models, and `xynolog-protocol.model` for each
table's model as data, which a generator writes as another language's
types. sdk's generator has the submodule at
`protocol/`, a link to it in `codegen/`, and `(vendored_dirs protocol)` in
`codegen/dune`. `Spec.load` reads a copy of `specs/src` and holds it to
every rule of `lib/`, so a consumer refuses what Protocol refuses. The
checks of the checkout itself, each file's text, the corpus and
`contract/ARCHIVIST.md`, are `check`'s alone.
