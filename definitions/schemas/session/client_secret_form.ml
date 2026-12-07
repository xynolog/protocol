open Xynolog_protocol_schema

let v =
  Author.schema_file "session" "ClientSecretForm"
    (Author.schema ~title:"ClientSecretForm"
       ~description:
         "The form a service account that holds a client secret posts to its \
          issuer's token endpoint for a client-credentials grant: its client \
          id and secret in the body (RFC 6749 §2.3.1). An account that holds a \
          key proves itself by the client assertion of \
          definitions/tables/session/client_assertion_cases.ml instead."
       ~type_:[ Object ]
       ~properties:
         [
           ( "grant_type",
             Author.schema
               ~description:
                 "The grant, \
                  definitions/tables/session/client_assertion_cases.ml's \
                  grantType."
               ~type_:[ String ]
               ~enum:[ String_literal "client_credentials" ]
               () );
           ( "client_id",
             Author.schema ~description:"The account's client id."
               ~type_:[ String ] () );
           ( "client_secret",
             Author.schema ~description:"The account's client secret."
               ~type_:[ String ] () );
         ]
       ~required:[ "grant_type"; "client_id"; "client_secret" ]
       ())
