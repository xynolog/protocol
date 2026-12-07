open Xynolog_protocol_schema

let v =
  Author.table_schema "vectors" "token-cases"
    (Author.schema
       ~description:
         "definitions/tables/vectors/token_cases.ml: the claims of the tokens \
          a Qdrant is presented."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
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
                        ("kb", Author.schema ~ref_:(Author.ref Kb_did.v) ());
                        ( "claims",
                          Author.schema
                            ~description:
                              "Each service's token's claims, by the service."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "smelter",
                                  Author.schema
                                    ~description:"The Smelter's token's claims."
                                    ~type_:[ Object ]
                                    ~properties:
                                      [
                                        ( "access",
                                          Author.schema
                                            ~description:"Global manage."
                                            ~type_:[ String ]
                                            ~enum:[ String_literal "m" ] () );
                                      ]
                                    ~required:[ "access" ]
                                    ~additional_properties:
                                      (Boolean_schema false) () );
                                ( "librarian",
                                  Author.schema
                                    ~description:
                                      "The Librarian's token's claims."
                                    ~type_:[ Object ]
                                    ~properties:
                                      [
                                        ( "access",
                                          Author.schema ~type_:[ Array ]
                                            ~items:
                                              (Author.schema ~type_:[ Object ]
                                                 ~properties:
                                                   [
                                                     ( "collection",
                                                       Author.schema
                                                         ~description:
                                                           "A collection of \
                                                            the knowledge \
                                                            base's vector \
                                                            index."
                                                         ~type_:[ String ]
                                                         ~pattern:
                                                           "^[0-9a-f]{64}-(resources|annotations|declined)$"
                                                         () );
                                                     ( "access",
                                                       Author.schema
                                                         ~description:"Read."
                                                         ~type_:[ String ]
                                                         ~enum:
                                                           [
                                                             String_literal "r";
                                                           ] () );
                                                   ]
                                                 ~required:
                                                   [ "collection"; "access" ]
                                                 ~additional_properties:
                                                   (Boolean_schema false) ())
                                            ~min_items:1 () );
                                      ]
                                    ~required:[ "access" ]
                                    ~additional_properties:
                                      (Boolean_schema false) () );
                              ]
                            ~required:[ "smelter"; "librarian" ]
                            ~additional_properties:(Boolean_schema false) () );
                      ]
                    ~required:[ "why"; "kb"; "claims" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
