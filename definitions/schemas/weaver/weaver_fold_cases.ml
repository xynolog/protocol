open Xynolog_protocol_schema

let v =
  Author.table_schema "weaver" "fold-cases"
    (Author.schema
       ~description:
         "definitions/tables/weaver/fold_cases.ml: what the Weaver's fold \
          leaves in the graph, from a history of recorded events."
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
                        ( "history",
                          Author.schema
                            ~description:
                              "The events as the Weaver is given them, in the \
                               order they are delivered."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Stored_event_response.v)
                                 ())
                            ~min_items:1 () );
                        ( "graph",
                          Author.schema
                            ~description:
                              "What the graph then holds, as a store answers \
                               it."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "resources",
                                  Author.schema ~type_:[ Array ]
                                    ~items:
                                      (Author.schema
                                         ~ref_:
                                           (Author.ref Resource_descriptor.v)
                                         ())
                                    () );
                                ( "annotations",
                                  Author.schema
                                    ~description:
                                      "Each as the graph's annotation codec \
                                       says the graph holds it."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema
                                         ~ref_:(Author.ref Annotation.v) ())
                                    () );
                                ( "conversations",
                                  Author.schema ~type_:[ Array ]
                                    ~items:Graph_store_cases.conversation () );
                              ]
                            ~required:
                              [ "resources"; "annotations"; "conversations" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "applied",
                          Author.schema
                            ~description:
                              "For each resource, the sequence of the last \
                               event of its log the Weaver has taken. A \
                               conversation's log is taken as well, and \
                               nothing is signalled of it."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema ~type_:[ Integer ] ~minimum:1.
                                 ~maximum:9007199254740991. ())
                            () );
                        ( "refused",
                          Author.schema
                            ~description:
                              "How many events the graph could not take as \
                               recorded, where there are any."
                            ~type_:[ Integer ] ~minimum:1.
                            ~maximum:9007199254740991. () );
                      ]
                    ~required:[ "why"; "history"; "graph"; "applied" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
