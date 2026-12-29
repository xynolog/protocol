open Xynolog_protocol_schema

(* What the events of a case come to, told apart by its members. *)
let comes_to title description properties =
  Author.schema ~title ~description ~type_:[ Object ] ~properties
    ~required:(List.map fst properties)
    ~additional_properties:(Boolean_schema false) ()

let json comment = Author.schema ~comment ()

let v =
  Author.table_schema "archivist" "event-rule-cases"
    (Author.schema
       ~description:
         "definitions/tables/archivist/event_rule_cases.ml: the events of a \
          stream, and what they add up to."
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
                        ( "events",
                          Author.schema
                            ~description:
                              "Every event of one stream, from its first."
                            ~type_:[ Array ]
                            ~items:
                              (json
                                 "The StoredEventResponse it is \
                                  (definitions/schemas/components/schemas/stored_event_response.ml).")
                            ~min_items:1 () );
                        ( "comesTo",
                          Author.schema
                            ~one_of:
                              [
                                comes_to "View" "A resource's."
                                  [
                                    ( "view",
                                      json
                                        "The ResourceView it is \
                                         (definitions/schemas/components/schemas/resource_view.ml)."
                                    );
                                  ];
                                comes_to "Vocabulary" "The vocabulary's."
                                  [
                                    ( "entityTypes",
                                      json
                                        "The EntityTypesProjection it is \
                                         (definitions/schemas/components/schemas/entity_types_projection.ml)."
                                    );
                                    ( "tagSchemas",
                                      json
                                        "The TagSchemasProjection it is \
                                         (definitions/schemas/components/schemas/tag_schemas_projection.ml)."
                                    );
                                  ];
                                comes_to "Conversation" "A conversation's."
                                  [
                                    ( "conversation",
                                      json
                                        "The Conversation it is \
                                         (definitions/schemas/components/schemas/conversation.ml)."
                                    );
                                    ( "runs",
                                      Author.schema
                                        ~description:
                                          "Each of its runs, with its tool \
                                           calls."
                                        ~type_:[ Array ]
                                        ~items:
                                          (json
                                             "The ConversationRunDetail it is \
                                              (definitions/schemas/components/schemas/conversation_run_detail.ml).")
                                        () );
                                  ];
                                comes_to "Misfit"
                                  "The last of the events does not fit those \
                                   before it, so they come to nothing."
                                  [
                                    ( "doesNotFit",
                                      Author.schema ~type_:[ Boolean ]
                                        ~enum:[ Bool_literal true ] () );
                                  ];
                              ]
                            () );
                      ]
                    ~required:[ "why"; "events"; "comesTo" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
