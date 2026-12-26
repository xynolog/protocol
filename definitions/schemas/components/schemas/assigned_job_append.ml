open Xynolog_protocol_schema

let v =
  Author.component "AssignedJobAppend"
    (Author.schema ~description:"A `job:assigned` to append." ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "job:assigned" ]
               () );
           ( "payload",
             Author.schema ~ref_:(Author.ref Job_assigned_payload.v) () );
         ]
       ~required:[ "type"; "payload" ]
       ~additional_properties:(Boolean_schema false) ())
