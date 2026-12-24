open Xynolog_protocol_schema

let v =
  Author.component "AnnotationSelector"
    (Author.schema
       ~description:
         "What the `selector` of a target, or of a body that links to a \
          passage, holds: one W3C selector, or several of the same segment."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Selector.v) ();
           Author.schema
             ~description:
               "Several selectors of the same segment, each a different way of \
                finding it"
             ~type_:[ Array ]
             ~items:(Author.schema ~ref_:(Author.ref Selector.v) ())
             ();
         ]
       ())
