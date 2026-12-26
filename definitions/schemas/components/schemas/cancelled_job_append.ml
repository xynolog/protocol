open Xynolog_protocol_schema

let v =
  Author.component "CancelledJobAppend"
    (Author.schema ~description:"A `job:cancelled` to append." ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "job:cancelled" ]
               () );
           ( "payload",
             Author.schema ~ref_:(Author.ref Job_cancelled_payload.v) () );
         ]
       ~required:[ "type"; "payload" ]
       ~additional_properties:(Boolean_schema false) ())
