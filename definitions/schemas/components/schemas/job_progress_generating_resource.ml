open Xynolog_protocol_schema

let v =
  Author.component "JobProgressGeneratingResource"
    (Author.schema ~description:"The model is generating the resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "generating-resource" ]
               () );
         ]
       ~required:[ "code" ] ())
