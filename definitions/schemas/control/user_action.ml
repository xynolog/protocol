open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "UserAction"
    (Author.schema ~title:"UserAction"
       ~description:
         "A sign-in waits for a person: open the verification page and enter \
          the code. The code is sent here and nowhere else — in no progress \
          line, no log record and no diagnostic."
       ~type_:[ Object ]
       ~properties:
         [
           ("requestId", Author.schema ~ref_:(Author.ref Request_id.v) ());
           ( "verificationUri",
             Author.schema
               ~description:"The page where the person enters the code."
               ~type_:[ String ] () );
           ( "verificationUriComplete",
             Author.schema
               ~description:
                 "The page with the code already in it, when the issuer offers \
                  one."
               ~type_:[ String ] () );
           ( "userCode",
             Author.schema ~description:"The code the person enters."
               ~type_:[ String ] () );
           ( "expiresInSeconds",
             Author.schema
               ~description:
                 "How long the code is good for, from when it was issued."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:
         [ "requestId"; "verificationUri"; "userCode"; "expiresInSeconds" ]
       ~additional_properties:(Boolean_schema false) ())
