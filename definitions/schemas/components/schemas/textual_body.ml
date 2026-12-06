open Xynolog_protocol_schema

let v =
  Author.component "TextualBody"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "TextualBody" ]
               () );
           ( "value",
             Author.schema
               ~description:"The text content (e.g., entity type name)"
               ~type_:[ String ] () );
           ( "purpose",
             Author.schema
               ~ref_:(Author.ref Body_purpose.v)
               ~description:"Why this body is included" () );
           ( "format",
             Author.schema ~description:"MIME type (defaults to text/plain)"
               ~type_:[ String ] () );
           ( "language",
             Author.schema ~description:"BCP 47 language tag" ~type_:[ String ]
               () );
         ]
       ~required:[ "type"; "value" ] ())
