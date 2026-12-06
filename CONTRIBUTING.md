# Contributing

Protocol changes affect independently released consumers. Keep one authoritative definition, in `definitions/`, update the relevant language-neutral cases with behavior changes, and link consumer implementation work to the exact protocol commit it supports.

## Change process

1. Describe the compatibility effect in the change.
2. Change the normative prose in `contract/`, and everything machine-readable in `definitions/`: Protocol written as OCaml values. Nobody edits a JSON file of `specs/` or a case file of the conformance corpus.
3. Add or adjust case tables when behavior changes. A table states its cases; each consumer records which of its tests runs it.
4. Run `make generate`, which prints `specs/` and the conformance corpus from `definitions/`, and commit what it writes with the change.
5. Run `make validate`, which holds Protocol to its rules and refuses a printed file that is not as `make generate` writes it. The conformance integration suites require implementation manifests and isolated external services; run those from the consumer repositories that provide them.

Consumers must pin a specific Git revision as a `protocol/` submodule. No generated output or build should silently follow `main`.
