open Xynolog_protocol_schema

let v =
  Author.component "AnnotationBodies"
    (Author.schema
       ~description:
         "What an annotation's `body` holds: one body, or a non-empty list of \
          them. There is no empty list: an annotation with nothing to say has \
          no `body`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Annotation_body.v) ();
           Author.schema
             ~description:
               "Non-empty array of mixed TextualBody (tagging) and \
                SpecificResource (linking) bodies"
             ~type_:[ Array ]
             ~items:(Author.schema ~ref_:(Author.ref Annotation_body.v) ())
             ~min_items:1 ();
         ]
       ())
