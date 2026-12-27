open Xynolog_protocol_schema

let v =
  Author.component "CompletedJobAppend"
    (Author.schema ~description:"A `job:completed` to append." ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "job:completed" ]
               () );
           ( "payload",
             Author.schema ~ref_:(Author.ref Job_completed_payload.v) () );
         ]
       ~required:[ "type"; "payload" ]
       ~additional_properties:(Boolean_schema false) ())
