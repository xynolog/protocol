open Xynolog_protocol_schema

(* What a read of a resource names in its `Accept` to be given this. *)
let media_type = "application/ld+json"

let v =
  Author.component "GetResourceResponse"
    (Author.schema
       ~description:
         "A resource's description, in JSON-LD: its descriptor, which lists \
          its representations, and all its annotations."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resource",
             Author.schema ~ref_:(Author.ref Resource_descriptor.v) () );
           ( "annotations",
             Author.schema
               ~description:
                 "All annotations for the resource (highlights, references, \
                  assessments, etc.)"
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Annotation.v) ())
               () );
         ]
       ~required:[ "resource"; "annotations" ]
       ())
