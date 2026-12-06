open Xynolog_protocol_schema

let v =
  Author.component "CreateAnnotationRequest"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ("motivation", Author.schema ~ref_:(Author.ref Motivation.v) ());
           ("target", Author.schema ~ref_:(Author.ref Annotation_target.v) ());
           ( "body",
             Author.schema
               ~ref_:(Author.ref Annotation_bodies.v)
               ~description:
                 "Optional body. Omit for annotations whose motivation alone \
                  is meaningful (highlighting) or whose user-supplied content \
                  is empty. Shape matches Annotation.body."
               () );
         ]
       ~required:[ "target"; "motivation" ] ())
