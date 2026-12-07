open Xynolog_protocol_schema

let v =
  Author.table_schema "session" "client-assertion-cases"
    (Author.schema
       ~description:
         "definitions/tables/session/client_assertion_cases.ml: the client \
          assertion a service account that holds a key signs in with."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "form",
             Author.schema ~description:"The form's fields, in order."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ~min_length:1 ())
               ~min_items:1 () );
           ( "grantType",
             Author.schema
               ~ref_:
                 (Author.ref_at Client_secret_form.v "/properties/grant_type")
               () );
           ( "assertionType",
             Author.schema
               ~description:
                 "The assertion's type, the form's `client_assertion_type`."
               ~type_:[ String ] ~min_length:1 () );
           ( "lifetimeSeconds",
             Author.schema
               ~description:"How long an assertion is good for, in seconds."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "thumbprints",
             Author.schema ~description:"Keys and their thumbprints."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "why",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Case_table.v
                                 "/properties/cases/items/properties/why")
                            () );
                        ( "jwk",
                          Author.schema
                            ~description:"A public key, as a JWK (RFC 7517)."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "kty",
                                  Author.schema ~description:"The key's type."
                                    ~type_:[ String ] ~min_length:1 () );
                                ( "n",
                                  Author.schema
                                    ~description:"The modulus, as base64url."
                                    ~type_:[ String ] ~min_length:1 () );
                                ( "e",
                                  Author.schema
                                    ~description:"The exponent, as base64url."
                                    ~type_:[ String ] ~min_length:1 () );
                              ]
                            ~required:[ "kty"; "n"; "e" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "thumbprint",
                          Author.schema
                            ~description:
                              "The key's thumbprint (RFC 7638), as base64url."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "why"; "jwk"; "thumbprint" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "why",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Case_table.v
                                 "/properties/cases/items/properties/why")
                            () );
                        ( "jwk",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/thumbprints/items/properties/jwk")
                            () );
                        ( "clientId",
                          Author.schema
                            ~description:"The service account's client id."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "tokenEndpoint",
                          Author.schema
                            ~description:"The issuer's token endpoint."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "issuedAt",
                          Author.schema
                            ~description:
                              "When the assertion is made, in seconds since \
                               the Unix epoch."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "jti",
                          Author.schema ~description:"A value never sent twice."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "header",
                          Author.schema
                            ~description:"The assertion's JOSE header."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "alg",
                                  Author.schema
                                    ~description:"The signature's algorithm."
                                    ~type_:[ String ] ~min_length:1 () );
                                ( "kid",
                                  Author.schema
                                    ~description:"The key's id: its thumbprint."
                                    ~type_:[ String ] ~min_length:1 () );
                              ]
                            ~required:[ "alg"; "kid" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "claims",
                          Author.schema ~description:"The assertion's claims."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "iss",
                                  Author.schema ~type_:[ String ] ~min_length:1
                                    () );
                                ( "sub",
                                  Author.schema ~type_:[ String ] ~min_length:1
                                    () );
                                ( "aud",
                                  Author.schema ~type_:[ String ] ~min_length:1
                                    () );
                                ( "jti",
                                  Author.schema ~type_:[ String ] ~min_length:1
                                    () );
                                ( "iat",
                                  Author.schema ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "exp",
                                  Author.schema ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                              ]
                            ~required:
                              [ "iss"; "sub"; "aud"; "jti"; "iat"; "exp" ]
                            ~additional_properties:(Boolean_schema false) () );
                      ]
                    ~required:
                      [
                        "why";
                        "jwk";
                        "clientId";
                        "tokenEndpoint";
                        "issuedAt";
                        "jti";
                        "header";
                        "claims";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:
         [
           "form";
           "grantType";
           "assertionType";
           "lifetimeSeconds";
           "thumbprints";
           "cases";
         ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
