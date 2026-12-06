open Xynolog_protocol_schema

let v =
  Author.component "JobProgressAnalyzing"
    (Author.schema ~description:"Analyzing the content." ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "analyzing" ]
               () );
         ]
       ~required:[ "code" ] ())
