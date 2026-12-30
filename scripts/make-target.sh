#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
source "$ROOT/build-tools/container-runtime.sh"
RUNTIME="$(detect_container_runtime)"
TARGET="${1:-}"

case "$TARGET" in
  generate|validate) ;;
  *)
    echo 'Usage: scripts/make-target.sh {generate|validate}' >&2
    exit 2
    ;;
esac

# The compiler, in the OCaml toolchain's image, on a copy of the checkout.
# "validate": it builds, its layout is ocamlformat's, its tests pass, and it
# holds Protocol as definitions/ writes it, each table what its schema says,
# the contract documents that name what the model states, and the printer
# to the files the index lists; the OCaml conformance harness, a dune
# project of its own in conformance/ocaml, builds, its layout is
# ocamlformat's, and its cases that need no store pass, the census among
# them; and the printer writes Protocol into a directory of its own.
# "generate": it builds, and writes each JSON file of specs/src, each bundle,
# each case of the corpus and the types for Lean as the printer writes it of
# definitions/. Either way what the printer writes leaves the container as a
# tar stream on standard output, so it is the checkout's user's. Progress is on
# standard error.
compiler() {
  bash "$ROOT/build-tools/ocaml/toolchain-image.sh" "$ROOT" "$ROOT/conformance/ocaml" >&2
  "$RUNTIME" run --rm \
    --volume "$ROOT:/source:ro" \
    --volume "$ROOT/scripts/ocaml-toolchain.curlrc:/home/opam/.curlrc:ro" \
    --workdir /tmp \
    --memory 4g \
    xynolog-ocaml-toolchain bash -euc '
      exec 3>&1 1>&2
      mkdir /tmp/protocol
      tar -C /source --exclude=./_build --exclude=./conformance/ocaml/_build --exclude=./lean/.lake -cf - . | tar -C /tmp/protocol -xf -
      cd /tmp/protocol
      printf "==> Building the compiler\n"
      dune build @all
      if [[ "$0" == generate ]]; then
        printf "==> Writing each file as the printer writes it\n"
        dune exec -- xynolog-protocol generate . > /tmp/written
        tar -cf - -T /tmp/written >&3
        exit
      fi
      dune build @fmt
      printf "==> Testing the compiler\n"
      dune test
      printf "==> Reading the specifications\n"
      dune exec -- xynolog-protocol check .
      printf "==> Building the conformance harness\n"
      dune build --root conformance/ocaml @all
      dune build --root conformance/ocaml @fmt
      printf "==> Testing the conformance harness\n"
      dune test --root conformance/ocaml
      printf "==> Printing Protocol\n"
      dune exec -- xynolog-protocol generate /tmp/printed > /tmp/written
      tar -C /tmp/printed -cf - -T /tmp/written >&3' "$1"
}

# Lean, in an image of its own (ci-images.json), on a copy of lean/ and what the
# printer wrote, the tar stream "$1": every module builds, so every proof holds
# with no gap in it, Check.lean holds the types, the functions, the Steward's
# rules and the control API's steps to what is printed of them, and each of
# WriteCases.lean, WriteAskCases.lean and WriteSequenceCases.lean holds the
# cases that Lean writes to what it writes now. The two lie as in a checkout,
# for Lean reads its types from specs/lean.
lean() {
  local image
  image="$(python3 "$ROOT/build-tools/ci-images.py" --root "$ROOT" built lean)"
  "$RUNTIME" run --rm --interactive \
    --volume "$ROOT/lean:/source:ro" \
    --workdir /tmp \
    --memory 4g \
    "$image" bash -euc '
      mkdir -p /tmp/protocol/lean
      tar -C /tmp/protocol -xf -
      tar -C /source --exclude=./.lake -cf - . | tar -C /tmp/protocol/lean -xf -
      cd /tmp/protocol/lean
      printf "==> Building Lean, and every proof\n"
      lake build --wfail
      printf "==> Holding Lean to what the printer wrote\n"
      lake exe check ../specs/src
      printf "==> Holding the cases to the ways the rules could be wrong\n"
      lake exe cases ../specs/src
      lake exe asks ../specs/src
      lake exe sequences ../specs/src' < "$1"
}

# The directories the printer writes into. "generate" removes what git ignores
# in them before it writes the print there, so no file an earlier print wrote
# outlives it.
printed_directories=(specs conformance/sdk conformance/worker)

# The printer writes nothing outside printed_directories, Protocol tracks no
# file it writes, and its .gitignore ignores each one, so a printed tree laid
# over a checkout leaves it as committed: git check-ignore matches no pattern
# ("::") to a path it tracks or ignores not.
census() {
  local outside
  outside="$(awk -v directories="${printed_directories[*]}" '
    BEGIN { count = split(directories, directory, " ") }
    {
      for (i = 1; i <= count; i++) if (index($0, directory[i] "/") == 1) next
      print
    }' "$1")"
  if [[ -n "$outside" ]]; then
    printf '%s\n' "$outside" >&2
    echo "The printer writes $(wc -l <<< "$outside" | tr -d ' ') files outside ${printed_directories[*]} (above)" >&2
    exit 1
  fi
  local verdicts status=0
  verdicts="$(git -C "$ROOT" check-ignore --stdin --non-matching --verbose < "$1")" || status=$?
  if ((status > 1)); then
    exit "$status"
  fi
  local unheld
  unheld="$(awk -F '\t' '$1 == "::" { print $2 }' <<< "$verdicts")"
  if [[ -n "$unheld" ]]; then
    printf '%s\n' "$unheld" >&2
    echo "Protocol tracks, or does not ignore, $(wc -l <<< "$unheld" | tr -d ' ') files the printer writes (above)" >&2
    exit 1
  fi
  echo "Protocol tracks none of the $(wc -l < "$1" | tr -d ' ') files the printer writes, and ignores each"
}

output="$(mktemp)"
written="$(mktemp)"
trap 'rm -f "$output" "$written"' EXIT
compiler "$TARGET" > "$output"
case "$TARGET" in
  generate)
    git -C "$ROOT" clean -f -d -X -q -- "${printed_directories[@]}"
    tar -C "$ROOT" -xf "$output"
    ;;
  validate)
    tar -tf "$output" > "$written"
    census "$written"
    lean "$output"
    ;;
esac
