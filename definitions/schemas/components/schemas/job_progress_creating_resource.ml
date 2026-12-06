open Xynolog_protocol_schema

let v =
  Author.component "JobProgressCreatingResource"
    (Author.schema ~description:"Writing the generated resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "creating-resource" ]
               () );
         ]
       ~required:[ "code" ] ())
