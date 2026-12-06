open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "DeviceCode"
    (Author.schema ~title:"DeviceCode"
       ~description:
         "What a device-authorization grant (RFC 8628) shows the person \
          signing in: the code they enter, and where."
       ~type_:[ Object ]
       ~properties:
         [
           ( "userCode",
             Author.schema
               ~description:"The code the person enters at the issuer."
               ~type_:[ String ] () );
           ( "verificationUri",
             Author.schema ~description:"Where the person enters it."
               ~type_:[ String ] () );
           ( "verificationUriComplete",
             Author.schema
               ~description:
                 "Where the person goes to sign in with the code already \
                  entered, when the issuer gives one."
               ~type_:[ String ] () );
           ( "expiresIn",
             Author.schema
               ~description:"How many seconds the code stays good for."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "userCode"; "verificationUri"; "expiresIn" ]
       ~additional_properties:(Boolean_schema false) ())
