.DEFAULT_GOAL := validate

.PHONY: help bundle generate reader validate

# `make help` prints the `##` lines below, in order (build-tools/make-help.awk).
# Every target runs the reader in the OCaml toolchain's container
# (scripts/make-target.sh).
##@ Xynolog Protocol: make [target] [VARIABLE=value ...]
##@ Variables
## CONTAINER_RUNTIME=name: container|docker|podman; else the first to respond

help:
	@awk -f build-tools/make-help.awk Makefile Makefile

##@ Validate
## validate: Everything reader does, then bundle each OpenAPI document of definitions/ into specs/openapi.json and specs/archivist.openapi.json
validate:
	bash scripts/make-target.sh validate

##@ Steps
## bundle: Bundle each OpenAPI document of definitions/ into specs/openapi.json and specs/archivist.openapi.json with the reader
bundle:
	bash scripts/make-target.sh bundle

## generate: Write each JSON file of specs/src and each case of the conformance corpus as the reader's printer writes it of definitions/
generate:
	bash scripts/make-target.sh generate

## reader: Build and test the reader, and hold Protocol as definitions/ writes it with it, each table through the model its schema gives, the contract documents that name what they state and each JSON file of the specifications as its printer writes it, then build the OCaml conformance harness and run its cases that need no store
reader:
	bash scripts/make-target.sh reader
