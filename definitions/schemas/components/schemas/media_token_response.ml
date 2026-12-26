open Xynolog_protocol_schema

let v =
  Author.component "MediaTokenResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "token",
             Author.schema
               ~description:
                 "The media token, for the `token` query parameter of `GET \
                  /api/resources/{id}`, beside the `checksum` it was asked \
                  for."
               ~type_:[ String ] () );
           ( "expiresInSeconds",
             Author.schema
               ~description:
                 "How long the token is good for, from when it was minted: its \
                  `exp` less its `iat`."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "token"; "expiresInSeconds" ]
       ())
