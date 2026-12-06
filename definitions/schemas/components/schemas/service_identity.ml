open Xynolog_protocol_schema

let v =
  Author.component "ServiceIdentity"
    (Author.schema
       ~description:
         "The identity provider a service's account signs in at, by its issuer."
       ~type_:[ Object ]
       ~properties:
         [
           ( "issuer",
             Author.schema
               ~description:
                 "The issuer URL, exactly as tokens carry it in `iss`."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "issuer" ] ~additional_properties:(Boolean_schema false) ())
