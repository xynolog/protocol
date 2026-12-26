open Xynolog_protocol_schema

let v =
  Author.component "FailedJobAppend"
    (Author.schema ~description:"A `job:failed` to append." ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "job:failed" ]
               () );
           ("payload", Author.schema ~ref_:(Author.ref Job_failed_payload.v) ());
         ]
       ~required:[ "type"; "payload" ]
       ~additional_properties:(Boolean_schema false) ())
