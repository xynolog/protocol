open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "AccessToken"
    (Author.schema ~title:"AccessToken"
       ~description:
         "An access token, as its issuer issued it: short-lived, and what a \
          session's transport sends as a Bearer token. Opaque to a client, \
          which reads nothing in it but its expiry."
       ~type_:[ String ] ~min_length:1 ())
