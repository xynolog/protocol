open Xynolog_protocol_schema

let v =
  Author.component "BrowseEventsResult"
    (Author.schema ~description:"Result of browsing events for a resource"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Get_events_response.v) () );
         ]
       ~required:[ "response" ] ())
