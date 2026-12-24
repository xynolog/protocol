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
           ( "selector",
             Author.schema
               ~ref_:(Author.ref Annotation_selector.v)
               ~description:
                 "The part of `source` this body leads to, where it leads to a \
                  part: a generated text's citation names the passage it cites \
                  so. Absent where it leads to the resource as a whole."
               () );
           ( "purpose",
             Author.schema
               ~ref_:(Author.ref Body_purpose.v)
               ~description:"Why this body is included" () );
         ]
       ~required:[ "type"; "source" ] ())
