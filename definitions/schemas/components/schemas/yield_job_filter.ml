open Xynolog_protocol_schema

let v =
  Author.component "YieldJobFilter"
    (Author.schema ~description:"`yield` jobs." ~type_:[ Object ]
       ~properties:
         [
           ( "jobType",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "yield" ] ()
           );
         ]
       ~required:[ "jobType" ] ~additional_properties:(Boolean_schema false) ())
