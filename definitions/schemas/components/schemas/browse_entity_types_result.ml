open Xynolog_protocol_schema

let v =
  Author.component "BrowseEntityTypesResult"
    (Author.schema ~description:"Result of browsing entity types"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Get_entity_types_response.v) () );
         ]
       ~required:[ "response" ] ())
