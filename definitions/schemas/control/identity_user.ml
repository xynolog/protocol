open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityUser"
    (Author.schema ~title:"IdentityUser"
       ~description:
         "An account in a knowledge base's launcher-managed identity realm. \
          Passwords and tokens are never included."
       ~type_:[ Object ]
       ~properties:
         [
           ( "email",
             Author.schema
               ~description:
                 "The account's sign-in name, normally its email address."
               ~type_:[ String ] () );
           ( "identity",
             Author.schema
               ~description:"The identity the account acts under in Xynolog."
               ~type_:[ String ] () );
           ( "enabled",
             Author.schema
               ~description:
                 "Whether the identity provider currently allows this account \
                  to sign in."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "email"; "identity"; "enabled" ]
       ~additional_properties:(Boolean_schema false) ())
