open Xynolog_protocol_schema

let v =
  Author.component "JobProgressAnalyzingTags"
    (Author.schema ~description:"Analyzing the content against the tag schema."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "analyzing-tags" ]
               () );
         ]
       ~required:[ "code" ] ())
