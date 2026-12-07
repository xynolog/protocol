open Xynolog_protocol_schema

let v =
  Author.table_schema "session" "open-resource-cases"
    (Author.schema
       ~description:
         "definitions/tables/session/open_resource_cases.ml: which of a \
          knowledge base's open resources a registry asks after, and which \
          stay open."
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
                        ( "kb",
                          Author.schema
                            ~description:
                              "What the knowledge base answers when asked to \
                               describe itself: `itself`, the did of the entry \
                               it was asked as; `unanswered`, nothing."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "itself";
                                String_literal "unanswered";
                              ]
                            () );
                        ( "open",
                          Author.schema
                            ~description:
                              "The ids of the resources open in it before the \
                               session is active."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~ref_:(Author.ref Resource_id.v) ())
                            () );
                        ( "resources",
                          Author.schema
                            ~description:
                              "What the knowledge base answers when asked for \
                               each resource, by its id: `ready`, its \
                               description; `gone`, `bus.not-found`; \
                               `unanswered`, nothing."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema ~type_:[ String ]
                                 ~enum:
                                   [
                                     String_literal "ready";
                                     String_literal "gone";
                                     String_literal "unanswered";
                                   ]
                                 ())
                            () );
                        ( "asked",
                          Author.schema
                            ~description:
                              "The ids of the resources the registry asks for, \
                               compared as a set."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~ref_:(Author.ref Resource_id.v) ())
                            () );
                        ( "stillOpen",
                          Author.schema
                            ~description:
                              "The ids of the resources open once the checks \
                               are done, compared as a set."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~ref_:(Author.ref Resource_id.v) ())
                            () );
                      ]
                    ~required:
                      [ "why"; "kb"; "open"; "resources"; "asked"; "stillOpen" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
