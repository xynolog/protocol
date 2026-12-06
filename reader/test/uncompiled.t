What a value cannot be written without, or with, the compiler refuses: the
authored form does not compile, and its twin, which differs only there, does.
The census's copies of specs/src held each of these as the decoder's refusal
of a file.

  $ compile () {
  >   ocamlc -I ../schema/.xynolog_protocol_schema.objs/byte \
  >     -I ../lib/.xynolog_protocol.objs/byte -c "$1"
  > }

A client-surface method states what it returns: None, where it returns nothing.

  $ cat > returns.ml <<EOF
  > open Xynolog_protocol.Tables.Client_surface
  > let _ : methods_item =
  >   { method_ = "status"; shape = Promise; via = Local { local = "status" };
  >     parameters = []; returns = None; cases = [] }
  > EOF
  $ compile returns.ml
  $ cat > no_returns.ml <<EOF
  > open Xynolog_protocol.Tables.Client_surface
  > let _ : methods_item =
  >   { method_ = "status"; shape = Promise; via = Local { local = "status" };
  >     parameters = []; cases = [] }
  > EOF
  $ compile no_returns.ml
  File "no_returns.ml", lines 3-4, characters 2-33:
  3 | ..{ method_ = "status"; shape = Promise; via = Local { local = "status" };
  4 |     parameters = []; cases = [] }
  Error: Some record fields are undefined: returns
  [2]

A state unit's member states what it gives.

  $ cat > gives.ml <<EOF
  > open Xynolog_protocol.Tables.Client_surface
  > let _ : item_members_item = { member = "cancelPending"; gives = Cancels }
  > EOF
  $ compile gives.ml
  $ cat > no_gives.ml <<EOF
  > open Xynolog_protocol.Tables.Client_surface
  > let _ : item_members_item = { member = "cancelPending" }
  > EOF
  $ compile no_gives.ml
  File "no_gives.ml", line 2, characters 28-56:
  2 | let _ : item_members_item = { member = "cancelPending" }
                                  ^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: Some record fields are undefined: gives
  [2]

A JSON Schema states only the keywords the model knows. The compiler's
refusal lists every keyword Author.schema takes; its last line names the one
it does not.

  $ cat > known.ml <<EOF
  > open Xynolog_protocol_schema
  > let _ = Author.component "Unknown" (Author.schema ~type_:[ String ] ())
  > EOF
  $ compile known.ml
  $ cat > unknown.ml <<EOF
  > open Xynolog_protocol_schema
  > let _ =
  >   Author.component "Unknown"
  >     (Author.schema ~type_:[ String ] ~content_encoding:"base64" ())
  > EOF
  $ compile unknown.ml 2>&1 | tail -n 1
  This argument cannot be applied with label ~content_encoding
