open Xynolog_protocol_schema

let v =
  Author.component "CloneResourceWithTokenResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "token",
             Author.schema ~description:"Generated clone token"
               ~type_:[ String ] () );
           ( "expiresAt",
             Author.schema ~description:"ISO 8601 timestamp when token expires"
               ~type_:[ String ] () );
           ( "resource",
             Author.schema ~ref_:(Author.ref Resource_descriptor.v) () );
         ]
       ~required:[ "token"; "expiresAt"; "resource" ]
       ())
