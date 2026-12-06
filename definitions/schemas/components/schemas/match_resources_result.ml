open Xynolog_protocol_schema

let v =
  Author.component "MatchResourcesResult"
    (Author.schema ~description:"Result of searching resources by text"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Match_resources_response.v) () );
         ]
       ~required:[ "response" ] ())
