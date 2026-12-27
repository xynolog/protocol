open Xynolog_protocol_schema

let v =
  Author.component "ReleasedJobAppend"
    (Author.schema ~description:"A `job:released` to append." ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "job:released" ]
               () );
           ( "payload",
             Author.schema ~ref_:(Author.ref Job_released_payload.v) () );
         ]
       ~required:[ "type"; "payload" ]
       ~additional_properties:(Boolean_schema false) ())
