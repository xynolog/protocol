open Xynolog_protocol_schema

let v =
  Author.component "GetResourceResponse"
    (Author.schema ~type_:[ Object ]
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
