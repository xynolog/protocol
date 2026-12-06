open Xynolog_protocol_schema

let v =
  Author.component "GetResourceByTokenResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "sourceResource",
             Author.schema ~ref_:(Author.ref Resource_descriptor.v) () );
           ( "expiresAt",
             Author.schema ~description:"ISO 8601 timestamp when token expires"
               ~type_:[ String ] () );
         ]
       ~required:[ "sourceResource"; "expiresAt" ]
       ())
