What a value cannot be written without, or with, OCaml's compiler refuses:
the authored form does not compile, and its twin, which differs only there,
does.

  $ compile () {
  >   ocamlc -I ../schema/.xynolog_protocol_schema.objs/byte \
  >     -I ../lib/.xynolog_protocol.objs/byte -c "$1"
  > }
  $ definitions=../../definitions
  $ compile_definitions () {
  >   ocamlc -I ../schema/.xynolog_protocol_schema.objs/byte \
  >     -I ../lib/.xynolog_protocol.objs/byte \
  >     -I $definitions/schemas/.definitions_schemas.objs/byte \
  >     -I $definitions/gateway/.definitions_gateway.objs/byte \
  >     -I $definitions/archivist/.definitions_archivist.objs/byte \
  >     -I $definitions/tables/.definitions_tables.objs/byte \
  >     -I $definitions/corpus/.definitions_corpus.objs/byte \
  >     -open Xynolog_protocol_schema -open Xynolog_protocol -c "$1"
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

A recorded event says which stream of the record it is in.

  $ cat > stream.ml <<EOF
  > open Xynolog_protocol.Tables.Bus_registry
  > let _ : stored_event =
  >   { channel = "a:b"; event = "a:b"; payload = "B"; enriched = None;
  >     stream = { kind = Vocabulary; named_by = None }; validate = None;
  >     docs = { lead = []; trailing = "" };
  >     schema_docs = { lead = []; trailing = "" } }
  > EOF
  $ compile stream.ml
  $ cat > no_stream.ml <<EOF
  > open Xynolog_protocol.Tables.Bus_registry
  > let _ : stored_event =
  >   { channel = "a:b"; event = "a:b"; payload = "B"; enriched = None;
  >     validate = None;
  >     docs = { lead = []; trailing = "" };
  >     schema_docs = { lead = []; trailing = "" } }
  > EOF
  $ compile no_stream.ml 2>&1 | tail -n 1
  Error: Some record fields are undefined: stream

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

A JSON Schema states only the keywords the model knows. OCaml's compiler
refuses another, listing every keyword Author.schema takes; its last line
names the one it does not.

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

Every table's schema has its table: definitions/' index assembles Tables.t,
whose every field is a table its schema's model names, from every table
module. The index without one table's module does not compile.

  $ cp $definitions/index.ml index.ml
  $ compile_definitions index.ml
  $ grep -v "media_types_cases = " index.ml > no_table.ml
  $ compile_definitions no_table.ml 2>&1 | tail -n 1
  Error: Some record fields are undefined: media_types_cases

Every table has its schema: a table's rows are of the types its schema's
model gives, and a table whose schema is gone does not compile.

  $ cp $definitions/tables/media_types/cases.ml table.ml
  $ compile_definitions table.ml
  $ sed "s/Tables.Media_types_cases/Tables.Media_types_lost/" table.ml > no_schema.ml
  $ compile_definitions no_schema.ml 2>&1 | tail -n 1
  Error: Unbound module Xynolog_protocol.Tables.Media_types_lost
