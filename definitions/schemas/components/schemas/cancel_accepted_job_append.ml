open Xynolog_protocol_schema

let v =
  Author.component "CancelAcceptedJobAppend"
    (Author.schema ~description:"A `job:cancel-accepted` to append."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "job:cancel-accepted" ]
               () );
           ( "payload",
             Author.schema ~ref_:(Author.ref Job_cancel_accepted_payload.v) ()
           );
         ]
       ~required:[ "type"; "payload" ]
       ~additional_properties:(Boolean_schema false) ())
