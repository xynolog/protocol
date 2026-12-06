open Xynolog_protocol_schema

let v =
  Author.component "BrowseResourcesResult"
    (Author.schema ~description:"Result of browsing resources" ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref List_resources_response.v) () );
         ]
       ~required:[ "response" ] ())
