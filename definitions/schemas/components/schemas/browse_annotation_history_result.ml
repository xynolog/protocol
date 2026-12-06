open Xynolog_protocol_schema

let v =
  Author.component "BrowseAnnotationHistoryResult"
    (Author.schema ~description:"Result of browsing annotation history"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema
               ~ref_:(Author.ref Get_annotation_history_response.v)
               () );
         ]
       ~required:[ "response" ] ())
