# The compiler

Protocol's compiler, in OCaml: the dune package `xynolog-protocol`, from
the repository's root `dune-project`. It holds Protocol, written as OCaml
values in [`../definitions`](../definitions), to the rules a schema cannot
state, types each table by a model derived from its schema, and prints
`specs/src`, each OpenAPI document's bundle and the conformance corpus from
it, for whoever runs `make generate`: Protocol keeps none of what it prints.
Every check of Protocol is the compiler's, and Protocol's consumers read
Protocol through it rather than restating it: sdk's generator, and the
conformance harness in
[`../conformance/ocaml`](../conformance/ocaml/README.md).

## The program

`xynolog-protocol` takes the repository's root:

| Command | What it does |
| --- | --- |
| `xynolog-protocol check ROOT` | Holds Protocol as `definitions/` writes it to every rule of `lib/`, every table through its schema's model; holds the conformance corpus and `contract/ARCHIVIST.md` to the spec, and that page to what `lean/` says of what each event changes and of what the Archivist accepts (`Shown_rules`), `contract/LAUNCHER-CONTROL.md` to what it says of what becomes of a request (`Control_page`), and `contract/STEWARD.md` to the rules and the definitions it prints (`Steward_rules`), and the directory of the fixtures to the extraction table; holds the printer to the index: it writes each file a value the index lists is placed at, each bundle, and no other (`Print`); and refuses a Markdown link to what the checkout does not have, and one to a file the printer writes, or to a directory of them, naming the module in `definitions/` it is written of (`Links`), and the name of a knowledge base's folder in any file but the layout's module (`Folder_rules`). It reads no file the printer writes. |
| `xynolog-protocol generate ROOT` | Writes each JSON file of `specs/src`, each OpenAPI document as one file (`specs/openapi.json`, `specs/archivist.openapi.json`), each case of the corpus and the types for Lean (`Lean_types`) as the printer writes it of `definitions/`, and prints each file's path. |

Each refusal is printed with its file and JSON pointer, and any refusal fails
the run. `make validate` runs `check` and `make generate` runs `generate`,
in the OCaml toolchain's container
([`../scripts/make-target.sh`](../scripts/make-target.sh)). `make generate`
then, on the host, removes what git ignores in the directories the printer
writes into, and writes the print there, so no file an earlier print wrote
outlives it. `make validate` then prints Protocol into a directory of its
own and, on the host, refuses each file the printer writes that git tracks
or ignores by no pattern of Protocol's `.gitignore`, or that is outside
those directories, so a printed tree laid over a checkout leaves it as
committed. Last it gives that print to Lean ([`../lean/`](../lean/README.md)).

## What is where

| Directory | Library | What it holds |
| --- | --- | --- |
| [`schema/`](schema/) | `xynolog-protocol.schema` | JSON Schema 2020-12 and OpenAPI 3.1 as Protocol writes them (`Schema`, `Openapi`), each with its encoder, and what Protocol refuses of what a value written in OCaml can hold, the strict decoder the harness's models are built on (`Decode`), a value held to a schema (`Validate`), a `pattern` read as ECMA-262 reads it (`Pattern`), where each file is placed by its kind, area and name (`Places`), and `Author`, Protocol written as OCaml values, each placed by its kind, area and name and lowered to what a reader reads of its file, and walked to find those refusals in every schema and reference a value holds (`Author.checking`). |
| [`lib/`](lib/) | `xynolog-protocol` | `Spec`, the model, lowered from what `Author` places, with what the model says that Protocol does not and what of the directory of the fixtures is not as the extraction table names it; `Tables`, every table's model, derived at build time; the rules a schema cannot state, one module each (`*_rules.ml`, `Reply_bounds`, `Offset_units`, `Client_surface`); `Path_template`, a path of a layout with its parts filled or read back, and `Yaml_text`, a value as the YAML a person would write; `Corpus`, the conformance case files; `Bundle`; `Print`, each JSON file of `specs/src`, each bundle, each corpus case and the types for Lean printed from the model as its file's text, refused unless it is each file the index lists a value of and no other; `Lean_types`, the types of the schemas and of the recorded events as Lean's; `Lean_text`, what is read of a module of Lean's, and `Shown_rules`, `Control_page` and `Steward_rules`, what a page shows of it; `Links`, Protocol's Markdown links held to what it has and to no printed file; `Decimal`, a number in the fewest digits that read back as it; and `Repository`, where Protocol's files are and how a JSON value is spelled. |
| [`model/`](model/) | `xynolog-protocol.model` | `Model`, each table's model derived from its schema, given as a value, as data: its records, enums and variants, in the order they are written; and `Tables_ml`, which writes the models as OCaml. |
| [`derive/`](derive/) | | `derive.exe`, which writes `Model` as OCaml (`Tables_ml`), `Tables`, each model's types, encoders and stampers, and the decoders of the harness's models, which read its files, from `definitions/schemas/`' JSON Schemas as values: a dune rule in `lib/dune` runs it whenever one changes, so no derived model is committed. |
| [`index/`](index/) | | `index.exe`, which writes `definitions/`'s index from its files, each value listed by its kind and by its module's file, and `definitions/schemas/`' own, every JSON Schema: dune rules in `definitions/dune` and `definitions/schemas/dune` run it, so no index is committed. |
| [`bin/`](bin/) | | The `xynolog-protocol` program. |
| [`test/`](test/) | | The compiler's own tests, among them a census that the model, as `definitions/` writes it, refuses itself changed, that the walk over the model gives each schema and reference where its file holds it (`walked`), that the printer writes each file a value the index lists is placed at and no other (`printer`), that the directory of the fixtures holds what the extraction table names and a Markdown link to a file the printer writes is refused, as is the name of a knowledge base's folder outside the layout's module (`checkout`), and that what a value cannot be written without, or with, does not compile (`uncompiled.t`). |

## Reading Protocol from another repository

A consumer vendors its pinned Protocol and links the libraries:
`xynolog-protocol.schema` for the schema model alone, `xynolog-protocol`
for `Spec` and the tables' models, `xynolog-protocol.model` for each
table's model as data, which a generator writes as another language's
types, and `xynolog-protocol.definitions` for Protocol itself,
`Definitions.spec`, held to every rule of `lib/`. A consumer that reads the
printed files prints them with `Print.write`, given `Definitions.modules`,
each file it must write and the module it is written of. sdk's generator
has the submodule at `protocol/`, a link to it in `codegen/`, and
`(vendored_dirs protocol)` in `codegen/dune`. The checks of the checkout
itself, the directory of the fixtures, `contract/ARCHIVIST.md`,
`contract/LAUNCHER-CONTROL.md`, `contract/STEWARD.md`, the Markdown's links and
the name of a knowledge base's folder, are `check`'s alone.
