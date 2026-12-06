open Xynolog_protocol_schema

let v =
  Author.component "SpecificResource"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "SpecificResource" ]
               () );
           ( "source",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The id of the resource this body leads to" () );
           ( "purpose",
             Author.schema
               ~ref_:(Author.ref Body_purpose.v)
               ~description:"Why this body is included" () );
         ]
       ~required:[ "type"; "source" ] ())
