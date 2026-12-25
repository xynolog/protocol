open Xynolog_protocol_schema

let v =
  Author.component "JobProgressGeneratingResource"
    (Author.schema ~description:"The resource is being generated."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "generating-resource" ]
               () );
         ]
       ~required:[ "code" ] ())
