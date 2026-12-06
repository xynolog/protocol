open Xynolog_protocol_schema

let v =
  Author.component "MediaTokenRequest"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource ID to generate a media token for" ()
           );
         ]
       ~required:[ "resourceId" ] ())
