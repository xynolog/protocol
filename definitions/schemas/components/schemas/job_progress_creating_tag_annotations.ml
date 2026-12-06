open Xynolog_protocol_schema

let v =
  Author.component "JobProgressCreatingTagAnnotations"
    (Author.schema
       ~description:"Writing detected tag annotations back to the resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "creating-tag-annotations" ]
               () );
           ( "count",
             Author.schema ~description:"How many annotations are being created"
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "code"; "count" ] ())
