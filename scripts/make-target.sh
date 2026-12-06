#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
source "$ROOT/build-tools/container-runtime.sh"
RUNTIME="$(detect_container_runtime)"
TARGET="${1:-}"

case "$TARGET" in
  bundle|generate|reader|validate) ;;
  *)
    echo 'Usage: scripts/make-target.sh {bundle|generate|reader|validate}' >&2
    exit 2
    ;;
esac

# The reader, in the OCaml toolchain's image, on a copy of the checkout.
# "check": it builds, its layout is ocamlformat's, its tests pass, and it
# holds Protocol as definitions/ writes it, each table what its schema says,
# the contract documents that name what the specs state, and each JSON file
# of specs/src and of the corpus as the printer writes it; and the OCaml
# conformance harness, a dune project of its own in conformance/ocaml,
# builds, its layout is ocamlformat's, and its cases that need no store
# pass, the census among them. "bundle": it builds, and bundles each OpenAPI
# document of definitions/ into specs/. "generate": it builds, and writes each
# JSON file of specs/src and each case of the corpus as the printer writes
# it of definitions/. Bundles and written files reach the checkout as a
# tar stream on standard output, its progress on standard error, so they are
# the checkout's user's. "check-and-bundle": check, then bundle.
reader() {
  bash "$ROOT/build-tools/ocaml/toolchain-image.sh" "$ROOT" "$ROOT/conformance/ocaml" >&2
  "$RUNTIME" run --rm \
    --volume "$ROOT:/source:ro" \
    --volume "$ROOT/scripts/ocaml-toolchain.curlrc:/home/opam/.curlrc:ro" \
    --workdir /tmp \
    --memory 4g \
    xynolog-ocaml-toolchain bash -euc '
      exec 3>&1 1>&2
      mkdir /tmp/protocol
      tar -C /source --exclude=./_build --exclude=./conformance/ocaml/_build -cf - . | tar -C /tmp/protocol -xf -
      cd /tmp/protocol
      printf "==> Building the reader\n"
      dune build @all
      if [[ "$0" == generate ]]; then
        printf "==> Writing each file as the printer writes it\n"
        dune exec -- xynolog-protocol generate . > /tmp/written
        tar -cf - -T /tmp/written >&3
        exit
      fi
      if [[ "$0" != bundle ]]; then
        dune build @fmt
        printf "==> Testing the reader\n"
        dune test
        printf "==> Reading the specifications\n"
        dune exec -- xynolog-protocol check .
        printf "==> Building the conformance harness\n"
        dune build --root conformance/ocaml @all
        dune build --root conformance/ocaml @fmt
        printf "==> Testing the conformance harness\n"
        dune test --root conformance/ocaml
      fi
      if [[ "$0" != check ]]; then
        printf "==> Bundling the specifications\n"
        dune exec -- xynolog-protocol bundle .
        tar -cf - specs/openapi.json specs/archivist.openapi.json >&3
      fi' "$1"
}

case "$TARGET" in
  reader) reader check ;;
  bundle) reader bundle | tar -C "$ROOT" -xf - ;;
  generate) reader generate | tar -C "$ROOT" -xf - ;;
  validate) reader check-and-bundle | tar -C "$ROOT" -xf - ;;
esac
