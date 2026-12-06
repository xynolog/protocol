open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "IssuedTokens"
    (Author.schema ~title:"IssuedTokens"
       ~description:"The tokens an issuer issued at the end of a sign-in."
       ~type_:[ Object ]
       ~properties:
         [
           ( "access",
             Author.schema
               ~description:
                 "The access token: short-lived, sent as a Bearer token."
               ~type_:[ String ] () );
           ( "refresh",
             Author.schema
               ~description:
                 "The refresh token: what renews the access token without \
                  another sign-in."
               ~type_:[ String ] () );
         ]
       ~required:[ "access"; "refresh" ]
       ~additional_properties:(Boolean_schema false) ())
