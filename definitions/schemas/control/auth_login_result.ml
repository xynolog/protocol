open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "AuthLoginResult"
    (Author.schema ~title:"AuthLoginResult"
       ~description:
         "A completed sign-in, kept in the launcher's sign-in store. No token \
          is in it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "key",
             Author.schema ~description:"The stack's key in the sign-in store."
               ~type_:[ String ] () );
           ( "who",
             Author.schema
               ~description:
                 "Who the gateway says is signed in: their email, else their \
                  DID."
               ~type_:[ String ] () );
           ( "issuer",
             Author.schema
               ~description:
                 "The issuer the knowledge base named, where the person signed \
                  in."
               ~type_:[ String ] () );
         ]
       ~required:[ "key"; "who"; "issuer" ]
       ~additional_properties:(Boolean_schema false) ())
