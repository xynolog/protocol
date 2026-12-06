open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "AuthLogoutResult"
    (Author.schema ~title:"AuthLogoutResult"
       ~description:
         "The launcher's session for a stack, ended. Desktop's own session is \
          not touched."
       ~type_:[ Object ]
       ~properties:
         [
           ( "key",
             Author.schema
               ~description:
                 "The stack's key in the sign-in store. Absent when no stack \
                  is recorded."
               ~type_:[ String ] () );
           ( "wasSignedIn",
             Author.schema
               ~description:
                 "Whether a session was stored. false: nothing was done."
               ~type_:[ Boolean ] () );
           ( "revoked",
             Author.schema
               ~description:
                 "Whether the issuer revoked the session's refresh token. \
                  false with wasSignedIn: the local token is forgotten, and \
                  the refresh token stays valid at the issuer until it \
                  expires."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "wasSignedIn"; "revoked" ]
       ~additional_properties:(Boolean_schema false) ())
