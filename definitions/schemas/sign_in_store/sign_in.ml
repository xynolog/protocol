open Xynolog_protocol_schema

let v =
  Author.schema_file "sign-in-store" "SignIn"
    (Author.schema ~title:"SignIn"
       ~description:
         "One sign-in to a running stack's knowledge base, as the sign-in \
          store keeps it: the tokens an issuer issued to the script client, \
          and what a renewal and a sign-out need of that issuer, learned once \
          at sign-in. TOKENS, never a password. An entry of \
          <stateDir>/tokens.json (see \
          definitions/schemas/sign_in_store/README.md)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "token",
             Author.schema
               ~ref_:(Author.ref Access_token.v)
               ~description:
                 "The access token: short-lived, sent as a Bearer token."
               () );
           ( "refreshToken",
             Author.schema
               ~description:
                 "The refresh token: long-lived, and what renews the access \
                  token at the issuer without another sign-in. An entry with \
                  none cannot be renewed."
               ~type_:[ String ] () );
           ( "email",
             Author.schema
               ~description:
                 "Who signed in: the address the access token named when the \
                  sign-in was made, which is the one the gateway answers for \
                  it. For display. Absent when the token named none. A writer \
                  that renews an entry keeps it as it was."
               ~type_:[ String ] () );
           ( "obtainedAt",
             Author.schema
               ~description:
                 "When the access token was issued to this machine, RFC 3339 \
                  in UTC."
               ~type_:[ String ] ~format:Date_time () );
           ( "expiresAt",
             Author.schema
               ~description:
                 "When the access token stops working, RFC 3339 in UTC, so a \
                  reader can renew before sending a token it knows is dead. \
                  Absent when the issuer named no lifetime: the gateway's \
                  refusal is then the signal."
               ~type_:[ String ] ~format:Date_time () );
           ( "issuer",
             Author.schema
               ~description:
                 "The issuer the sign-in came from: the one the access token \
                  named when the sign-in was made. A writer that renews an \
                  entry keeps it."
               ~type_:[ String ] () );
           ( "tokenEndpoint",
             Author.schema
               ~description:
                 "The issuer's token endpoint, where the refresh grant is made."
               ~type_:[ String ] () );
           ( "revocationEndpoint",
             Author.schema
               ~description:
                 "The issuer's revocation endpoint (RFC 7009), where a \
                  sign-out tells it to forget the refresh token. Absent when \
                  the issuer has none."
               ~type_:[ String ] () );
         ]
       ~required:[ "token"; "obtainedAt"; "issuer"; "tokenEndpoint" ]
       ())
