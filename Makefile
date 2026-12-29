.DEFAULT_GOAL := validate

.PHONY: help generate validate

# `make help` prints the `##` lines below, in order (build-tools/make-help.awk).
# Every target runs the compiler in the OCaml toolchain's container, and
# validate runs Lean in its own (scripts/make-target.sh).
##@ Xynolog Protocol: make [target] [VARIABLE=value ...]
##@ Variables
## CONTAINER_RUNTIME=name: container|docker|podman; else the first to respond

help:
	@awk -f build-tools/make-help.awk Makefile Makefile

##@ Validate
## validate: Build and test the compiler, and hold Protocol as definitions/ writes it with it, each table through the model its schema gives, the contract documents that name what they state and the printer to the files the index lists, then build the OCaml conformance harness and run its cases that need no store, and refuse a file the printer writes that Protocol tracks or does not ignore, or that is outside the directories generate clears, then build lean/, every proof with it, and hold what each event changes to the printed cases
validate:
	bash scripts/make-target.sh validate

##@ Steps
## generate: Remove what git ignores in specs/, conformance/sdk and conformance/worker, so no file an earlier print wrote outlives it, then write each JSON file of specs/src, each OpenAPI document's bundle (specs/openapi.json, specs/archivist.openapi.json) and each case of the conformance corpus as the compiler's printer writes it of definitions/, all of which git ignores
generate:
	bash scripts/make-target.sh generate
