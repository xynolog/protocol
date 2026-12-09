open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "BeginAuthorizationOptions"
    (Author.schema ~title:"BeginAuthorizationOptions"
       ~description:
         "What starting an authorization-code grant is told: the knowledge \
          base to sign in to, where the issuer sends the person back, and, \
          re-authenticating, which registered knowledge base it is and what \
          the person believed they chose."
       ~type_:[ Object ]
       ~properties:
         [
           ("target", Author.schema ~ref_:(Author.ref Http_endpoint.v) ());
           ( "redirectUri",
             Author.schema
               ~description:"Where the issuer sends the person back to."
               ~type_:[ String ] () );
           ( "kbId",
             Author.schema
               ~description:
                 "The registered knowledge base being re-authenticated, rather \
                  than a new address connected to."
               ~type_:[ String ] () );
           ( "expectedDid",
             Author.schema ~ref_:(Author.ref Kb_did.v)
               ~description:
                 "The knowledge base's DID the person believed they chose: \
                  verified after, never assumed."
               () );
           ( "expectedName",
             Author.schema
               ~description:
                 "The knowledge base's name the person believed they chose: \
                  verified after, never assumed."
               ~type_:[ String ] () );
         ]
       ~required:[ "target"; "redirectUri" ]
       ~additional_properties:(Boolean_schema false) ())
