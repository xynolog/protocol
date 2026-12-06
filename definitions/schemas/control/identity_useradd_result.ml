open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityUseraddResult"
    (Author.schema ~title:"IdentityUseraddResult"
       ~description:
         "The created account's sign-in identity. A generated password is \
          present only in this one answer and is not stored by the launcher."
       ~type_:[ Object ]
       ~properties:
         [
           ( "email",
             Author.schema ~description:"The account's email address."
               ~type_:[ String ] () );
           ( "identity",
             Author.schema
               ~description:"The identity the account acts under in Xynolog."
               ~type_:[ String ] () );
           ( "created",
             Author.schema ~description:"Whether a new account was created."
               ~type_:[ Boolean ] () );
           ( "generatedPassword",
             Author.schema
               ~description:
                 "The generated password, returned once so the operator can \
                  share it with the user. Absent when the operator supplied \
                  the password."
               ~type_:[ String ] () );
         ]
       ~required:[ "email"; "identity"; "created" ]
       ~additional_properties:(Boolean_schema false) ())
