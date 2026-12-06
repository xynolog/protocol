open Xynolog_protocol_schema

let v =
  Author.component "GetAnnotationsResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "annotations",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Annotation.v) ())
               () );
           ( "total",
             Author.schema ~description:"Total number of annotations"
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "motivation",
             Author.schema ~ref_:(Author.ref Motivation.v)
               ~description:"Motivation filter applied (if any)" () );
         ]
       ~required:[ "annotations"; "total" ] ())
