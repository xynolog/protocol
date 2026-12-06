open Xynolog_protocol_schema

let v =
  Author.component "MediaTokenResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "token",
             Author.schema
               ~description:
                 "Short-lived media token for use as ?token= query parameter \
                  on resource URLs"
               ~type_:[ String ] () );
         ]
       ~required:[ "token" ] ())
