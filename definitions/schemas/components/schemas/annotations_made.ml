open Xynolog_protocol_schema

let v =
  Author.component "AnnotationsMade"
    (Author.schema ~description:"What a job made that annotates a resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "annotations",
             Author.schema
               ~description:
                 "How many annotations were added for the job and are still \
                  there. One that was there already was not added for it, so a \
                  job asked for twice makes none the second time."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "annotations" ] ~additional_properties:(Boolean_schema false)
       ())
