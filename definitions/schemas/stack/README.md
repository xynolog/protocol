# stack — the documents that describe a knowledge base's stack, and the Browser, worker and issuer every knowledge base shares

A knowledge base's repository commits its stack as documents in Kubernetes'
resource format (`apiVersion`, `kind`, `metadata`, `spec`), one file for each
document in `.xynolog/stack/`. Each kind is a group of services that lives
and dies together, and each document names every container it runs with its
image and its memory. A document never states where anything listens: the
documents refer to one another by `metadata.name`, and whoever runs the
stack places what they describe. The launcher places it on one machine; a
deployment elsewhere edits its own copy.

| Kind | Schema | Holds |
|---|---|---|
| `KnowledgeBase` | [`definitions/schemas/stack/stack_knowledge_base.ml`](stack_knowledge_base.ml) | the Gateway, the Dispatcher, the Archivist, the broker between them, and the issuer the knowledge base trusts: the machine's (`shared`, with the lifespan of the knowledge base's realm), or somebody else's (`external`) |
| `KnowledgeIndex` | [`definitions/schemas/stack/knowledge_index.ml`](knowledge_index.ml) | the graph store, the vector store, the embedding model, and the Librarian, the Smelter and the Weaver |
| `Inference` | [`definitions/schemas/stack/inference.ml`](inference.ml) | the providers a machine reaches, and the engine for each job and each Librarian actor ([`ArchivistEngines`](../components/schemas/archivist_engines.ml)) |

Every kind's `apiVersion` is [`definitions/schemas/stack/stack_api_version.ml`](stack_api_version.ml)'s:
`xynolog.org/v1alpha1`. The objects the kinds share are
[`definitions/schemas/stack/metadata.ml`](metadata.ml), [`definitions/schemas/stack/image.ml`](image.ml),
[`definitions/schemas/stack/resources.ml`](resources.ml), [`definitions/schemas/stack/memory_limit.ml`](memory_limit.ml),
[`definitions/schemas/stack/secret_ref.ml`](secret_ref.ml),
[`definitions/schemas/stack/host_port.ml`](host_port.ml) and [`definitions/schemas/stack/provider.ml`](provider.ml).
[`definitions/schemas/stack/runner.ml`](runner.ml) is the rule a knowledge base's daemons follow:
the launcher runs it, from `image` with `resources`, or somebody else does, at
`external`, never both. The vector store has a third way, `shared`: the one the
launcher runs for every knowledge base on the machine.

## Documents outside any knowledge base

What serves every knowledge base on a machine belongs to none of them, so its
document is kept in the launcher's state home, in `stack/`, and in no
knowledge base's repository. The first command that needs one and
finds none writes it from the launcher's catalog and says where; from then on
the file is what runs.

| Kind | Schema | File | Holds |
|---|---|---|---|
| `Browser` | [`definitions/schemas/stack/browser.ml`](browser.ml) | `stack/browser.yaml` | the Browser: its image, its memory, and the port it is published on, on this computer's loopback |
| `WorkerPool` | [`definitions/schemas/stack/worker_pool.ml`](worker_pool.ml) | `stack/workers.yaml` | how each worker on this machine runs (its image, its memory and its log level), and the workers the machine itself provides, each with its name, its providers and its engines. A knowledge base's Inference documents define the others |
| `Issuer` | [`definitions/schemas/stack/issuer.ml`](issuer.ml) | `stack/issuer.yaml` | the issuer the launcher runs for every knowledge base that names `shared`, with a realm for each: its image, its memory, the port it is published on, and the database it keeps the realms in |
| `VectorStore` | [`definitions/schemas/stack/vector_store.ml`](vector_store.ml) | `stack/vectors.yaml` | the vector store the launcher runs for every knowledge base that names `shared`, each knowledge base's index in collections of its own: its image, its memory, and the port it is published on |

## The project file

A knowledge base's project file, `.xynolog/config.yaml`, is held to
[`definitions/schemas/kb_identity/project_config.ml`](../kb_identity/project_config.ml): its
name, whether its changes are staged in git, and its identity. No stack
document restates any of it.

## A secret

A document never holds a secret. It names one with a
[`SecretRef`](secret_ref.ml): `apiKey: { fromEnv: ANTHROPIC_API_KEY }`. The
passwords of the daemons the launcher runs are the launcher's to generate and
keep, and no document names them.

## What holds a document to its schema

- **The cases.** [`definitions/tables/stack/cases.ml`](../../tables/stack/cases.ml) states, for a document, whether it
  is accepted, or refused where and why. The launcher
  (`cli/internal/launcher/stack/read_test.go`) runs every case, with the
  schemas it carries, and reads every document of its fixture knowledge base
  into its type.
- **The launcher's reader.** `cli/internal/launcher/stack` validates a
  document against its schema, naming the line of each refusal, and only then
  decodes it into its type. The types and the schema text are generated by
  the sdk's generator, which cli's `make generate` runs, and cli's
  `make check-generated`, which its CI runs, fails when they drift.
