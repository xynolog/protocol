open Xynolog_protocol_schema

let v =
  Author.component "BrowseTagSchemasResult"
    (Author.schema ~description:"Result of browsing tag schemas"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Get_tag_schemas_response.v) () );
         ]
       ~required:[ "response" ] ())
