open Xynolog_protocol_schema

let v =
  Author.table_schema "session" "registry-errors-cases"
    (Author.schema
       ~description:
         "definitions/tables/session/registry_errors_cases.ml: what a registry \
          says of the errors its active session says, and of those owed when \
          it closes."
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
                        ( "while",
                          Author.schema
                            ~description:
                              "When the session says them: `opening`, as the \
                               factory builds it; `active`, once the session \
                               is active."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "opening";
                                String_literal "active";
                              ]
                            () );
                        ( "said",
                          Author.schema
                            ~description:"What the session says, in order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema ~title:"Own"
                                       ~description:
                                         "A session's own error, by its code \
                                          of \
                                          definitions/tables/errors/codes.ml's \
                                          `session`."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "own",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at Errors_codes.v
                                                    "/properties/job/properties/codes/items/properties/code")
                                               () );
                                         ]
                                       ~required:[ "own" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Transport"
                                       ~description:
                                         "A transport's error, by its code of \
                                          definitions/tables/errors/codes.ml's \
                                          `transport`, and its message."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "transport",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at Errors_codes.v
                                                    "/properties/job/properties/codes/items/properties/code")
                                               () );
                                           ( "message",
                                             Author.schema
                                               ~description:
                                                 "What the transport's error \
                                                  says."
                                               ~type_:[ String ] () );
                                         ]
                                       ~required:[ "transport"; "message" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            ~min_items:1 () );
                        ( "registryErrors",
                          Author.schema
                            ~description:
                              "The codes said on the registry's errors up to \
                               the case's last effect, in order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:
                                   (Author.ref_at Errors_codes.v
                                      "/properties/job/properties/codes/items/properties/code")
                                 ())
                            () );
                        ( "permissionDenied",
                          Author.schema
                            ~description:
                              "The detail said through the session's signals \
                               as a refusal for lack of permission. Absent \
                               when no such refusal is said."
                            ~type_:[ String ] () );
                      ]
                    ~required:[ "why"; "while"; "said"; "registryErrors" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
           ( "closing",
             Author.schema ~description:"What a registry's close says."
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
                        ( "owed",
                          Author.schema
                            ~description:
                              "Whether the active session's client owes a save \
                               as the close begins."
                            ~type_:[ Boolean ] () );
                        ( "registryErrors",
                          Author.schema
                            ~description:
                              "Every code the registry says from its close \
                               until its errors end, in order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:
                                   (Author.ref_at Errors_codes.v
                                      "/properties/job/properties/codes/items/properties/code")
                                 ())
                            () );
                      ]
                    ~required:[ "why"; "owed"; "registryErrors" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "cases"; "closing" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
