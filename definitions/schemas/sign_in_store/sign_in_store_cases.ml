open Xynolog_protocol_schema

let v =
  Author.table_schema "sign-in-store" "cases"
    (Author.schema
       ~description:
         "definitions/tables/sign_in_store/cases.ml: where the launcher's \
          state home is, what a renewal of a kept sign-in writes and gives, \
          and the text the store is written as."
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
                        ( "os",
                          Author.schema ~ref_:(Author.ref System.v)
                            ~description:"The system the state home is on." ()
                        );
                        ( "home",
                          Author.schema
                            ~description:
                              "The home directory, or null when it is not set."
                            ~type_:[ String; Null ] () );
                        ( "xdgStateHome",
                          Author.schema
                            ~description:
                              "XDG_STATE_HOME, or null when it is not set."
                            ~type_:[ String; Null ] () );
                        ( "localAppData",
                          Author.schema
                            ~description:
                              "LOCALAPPDATA, or left out when it is not set."
                            ~type_:[ String ] () );
                        ( "dir",
                          Author.schema
                            ~description:
                              "The state home, or null when there is none."
                            ~type_:[ String; Null ] () );
                      ]
                    ~required:[ "why"; "os"; "home"; "xdgStateHome"; "dir" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
           ( "renewals",
             Author.schema
               ~description:"What a renewal of a kept sign-in writes and gives."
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
                        ( "kept",
                          Author.schema
                            ~description:
                              "A sign-in: its access token and its refresh \
                               token."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "token",
                                  Author.schema ~description:"The access token."
                                    ~type_:[ String ] ~min_length:1 () );
                                ( "refreshToken",
                                  Author.schema
                                    ~description:"The refresh token."
                                    ~type_:[ String ] ~min_length:1 () );
                              ]
                            ~required:[ "token"; "refreshToken" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "holding",
                          Author.schema
                            ~description:
                              "The access token the renewer holds, or null for \
                               none."
                            ~type_:[ String; Null ] () );
                        ( "meanwhile",
                          Author.schema
                            ~description:
                              "What another program does to the stack's \
                               sign-in, or null for nothing."
                            ~type_:[ Object; Null ]
                            ~properties:
                              [
                                ( "when",
                                  Author.schema ~type_:[ String ]
                                    ~enum:
                                      [
                                        String_literal "before";
                                        String_literal "during";
                                      ]
                                    () );
                                ( "does",
                                  Author.schema ~type_:[ String ]
                                    ~enum:
                                      [
                                        String_literal "renews";
                                        String_literal "signs-out";
                                      ]
                                    () );
                                ( "theirs",
                                  Author.schema
                                    ~ref_:
                                      (Author.local
                                         "/properties/renewals/items/properties/kept")
                                    () );
                              ]
                            ~required:[ "when"; "does" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "expired",
                          Author.schema
                            ~description:
                              "The access tokens minted already expired."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "issues",
                          Author.schema
                            ~description:
                              "What the issuer answers a grant with: no \
                               refresh token when it rotates none."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "token",
                                  Author.schema
                                    ~ref_:
                                      (Author.local
                                         "/properties/renewals/items/properties/kept/properties/token")
                                    () );
                                ( "refreshToken",
                                  Author.schema
                                    ~ref_:
                                      (Author.local
                                         "/properties/renewals/items/properties/kept/properties/refreshToken")
                                    () );
                              ]
                            ~required:[ "token" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "spends",
                          Author.schema
                            ~description:
                              "The refresh token the renewal's grant presents, \
                               or null when it makes no grant."
                            ~type_:[ String; Null ] () );
                        ( "leaves",
                          Author.schema
                            ~description:
                              "What the store then holds for the stack, or \
                               null for nothing."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/renewals/items/properties/kept")
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "gives",
                          Author.schema
                            ~description:
                              "The access token the renewal gives its holder, \
                               or null for none."
                            ~type_:[ String; Null ] () );
                      ]
                    ~required:
                      [
                        "why";
                        "kept";
                        "holding";
                        "meanwhile";
                        "expired";
                        "issues";
                        "spends";
                        "leaves";
                        "gives";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "layout",
             Author.schema
               ~description:
                 "The text the store is written as: what a writer that forgets \
                  the stack `local:gone` writes for each document it reads."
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
                        ( "read",
                          Author.schema
                            ~description:
                              "The text tokens.json holds when the row begins."
                            ~type_:[ String ] () );
                        ( "written",
                          Author.schema
                            ~description:
                              "The text tokens.json then holds, byte for byte, \
                               or null when the writer refuses the change and \
                               the file is still `read`."
                            ~type_:[ String; Null ] () );
                      ]
                    ~required:[ "why"; "read"; "written" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "cases"; "renewals"; "layout" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
