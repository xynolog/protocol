open Xynolog_protocol_schema

let v =
  Author.component "BrowseAnnotationResult"
    (Author.schema ~description:"Result of browsing a single annotation"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Get_annotation_response.v) () );
         ]
       ~required:[ "response" ] ())
