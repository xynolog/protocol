open Xynolog_protocol_schema

let v =
  Author.component "GatherAnnotationOptions"
    (Author.schema
       ~description:
         "Optional configuration for an annotation-focus gather, which windows \
          text around a mark. Distinct from the resource-focus options (depth \
          / maxResources / includeContent / includeSummary), which traverse \
          the resource graph."
       ~type_:[ Object ]
       ~properties:
         [
           ( "includeSourceContext",
             Author.schema
               ~description:
                 "Whether to include source context in the gathered result"
               ~type_:[ Boolean ] ~default:(Bool_literal true) () );
           ( "includeTargetContext",
             Author.schema
               ~description:
                 "Whether to include target context in the gathered result"
               ~type_:[ Boolean ] ~default:(Bool_literal true) () );
           ( "contextWindow",
             Author.schema
               ~description:
                 "How much of the text on each side of the annotation to \
                  include, counted in Unicode code points"
               ~type_:[ Integer ] ~default:(Int_literal 1000) ~minimum:1e+02
               ~maximum:5e+03 () );
         ]
       ())
