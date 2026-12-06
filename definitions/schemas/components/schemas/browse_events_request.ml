open Xynolog_protocol_schema

let v =
  Author.component "BrowseEventsRequest"
    (Author.schema ~description:"Request to browse events for a resource"
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ("type", Author.schema ~type_:[ String ] ());
           ("userId", Author.schema ~ref_:(Author.ref User_id.v) ());
           ( "limit",
             Author.schema ~type_:[ Integer ] ~minimum:1.
               ~maximum:9007199254740991. () );
         ]
       ~required:[ "resourceId" ] ())
