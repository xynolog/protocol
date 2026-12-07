open Xynolog_protocol_schema

let v =
  Author.table_schema "session" "oauth"
    (Author.schema
       ~description:
         "definitions/tables/session/oauth.ml: the clients a Xynolog client \
          signs in to the issuer as, and the scope every sign-in asks for."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "clients",
             Author.schema ~description:"The clients the realm registers."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema
                            ~description:
                              "What the client is named by in every SDK."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "id",
                          Author.schema
                            ~description:"The client id the realm registers."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "docs",
                          Author.schema
                            ~description:"Its documentation, in prose."
                            ~type_:[ String ] ~pattern:"\\S" () );
                      ]
                    ~required:[ "name"; "id"; "docs" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "scopes",
             Author.schema ~description:"What every sign-in asks for."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "value",
                     Author.schema
                       ~description:"The scopes, separated by a space."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "docs",
                     Author.schema ~description:"Its documentation, in prose."
                       ~type_:[ String ] ~pattern:"\\S" () );
                 ]
               ~required:[ "value"; "docs" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "$comment"; "clients"; "scopes" ]
       ~additional_properties:(Boolean_schema false) ())
