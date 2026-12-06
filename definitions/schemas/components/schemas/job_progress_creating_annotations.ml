open Xynolog_protocol_schema

let v =
  Author.component "JobProgressCreatingAnnotations"
    (Author.schema
       ~description:"Writing detected annotations back to the resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "creating-annotations" ]
               () );
           ( "count",
             Author.schema ~description:"How many annotations are being created"
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "code"; "count" ] ())
