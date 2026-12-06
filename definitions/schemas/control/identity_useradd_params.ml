open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityUseraddParams"
    (Author.schema ~title:"IdentityUseraddParams"
       ~description:
         "Create one account in the launcher-managed Keycloak realm for a \
          specific local knowledge base."
       ~type_:[ Object ]
       ~properties:
         [
           ("apiVersion", Author.schema ~ref_:(Author.ref Api_version.v) ());
           ("target", Author.schema ~ref_:(Author.ref Local_target.v) ());
           ( "email",
             Author.schema
               ~description:
                 "The email address that will sign in to this knowledge base."
               ~type_:[ String ] ~min_length:3 () );
           ( "password",
             Author.schema
               ~description:
                 "The user's password. Secret: carried only in this local \
                  control request, never in progress, diagnostics, or \
                  persistent state."
               ~type_:[ String ] ~min_length:1 () );
           ( "generatePassword",
             Author.schema
               ~description:
                 "Generate a random password in the launcher and return it \
                  once in the result."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "apiVersion"; "target"; "email"; "generatePassword" ]
       ~additional_properties:(Boolean_schema false)
       ~one_of:
         [
           Author.schema
             ~properties:
               [
                 ( "generatePassword",
                   Author.schema ~const:(Bool_literal false) () );
               ]
             ~required:[ "password" ] ();
           Author.schema
             ~properties:
               [
                 ( "generatePassword",
                   Author.schema ~const:(Bool_literal true) () );
               ]
             ~not_:(Author.schema ~required:[ "password" ] ())
             ();
         ]
       ())
