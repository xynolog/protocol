.DEFAULT_GOAL := validate

.PHONY: help generate validate

# `make help` prints the `##` lines below, in order (build-tools/make-help.awk).
# Every target runs the compiler in the OCaml toolchain's container
# (scripts/make-target.sh).
##@ Xynolog Protocol: make [target] [VARIABLE=value ...]
##@ Variables
## CONTAINER_RUNTIME=name: container|docker|podman; else the first to respond

help:
	@awk -f build-tools/make-help.awk Makefile Makefile

##@ Validate
## validate: Build and test the compiler, and hold Protocol as definitions/ writes it with it, each table through the model its schema gives, the contract documents that name what they state and each JSON file of the specifications, their bundles and the corpus as its printer writes it, then build the OCaml conformance harness and run its cases that need no store
validate:
	bash scripts/make-target.sh validate

##@ Steps
## generate: Write each JSON file of specs/src, each OpenAPI document's bundle (specs/openapi.json, specs/archivist.openapi.json) and each case of the conformance corpus as the compiler's printer writes it of definitions/
generate:
	bash scripts/make-target.sh generate
