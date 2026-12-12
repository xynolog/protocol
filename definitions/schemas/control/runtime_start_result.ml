open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RuntimeStartResult"
    (Author.schema ~title:"RuntimeStartResult"
       ~description:
         "runtime.start's result: the runtime, which answers. A runtime that \
          answered already is answered at once."
       ~type_:[ Object ]
       ~properties:
         [ ("runtime", Author.schema ~ref_:(Author.ref Runtime.v) ()) ]
       ~required:[ "runtime" ] ~additional_properties:(Boolean_schema false) ())
