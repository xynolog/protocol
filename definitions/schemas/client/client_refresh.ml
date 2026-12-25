open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "refresh"
    (Author.schema
       ~description:
         "definitions/tables/client/refresh.ml: what a Xynolog client asks \
          again for, and when."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "queries",
             Author.schema ~description:"The live queries." ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"Asks"
                          ~description:
                            "A live query that asks an operation of the \
                             registry, by its request's channel."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"A query, by its name."
                                  ~type_:[ String ] ~pattern:"^[a-z][A-Za-z]*$"
                                  () );
                              ( "per",
                                Author.schema
                                  ~description:
                                    "What one is kept per; absent, the \
                                     knowledge base has one."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "resource";
                                      String_literal "annotation";
                                      String_literal "filters";
                                      String_literal "resource-filters";
                                      String_literal "conversation";
                                      String_literal "conversation-run";
                                    ]
                                  () );
                              ( "asks",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Bus_registry.v
                                       "/properties/operations/items/properties/request")
                                  () );
                              ( "persisted",
                                Author.schema
                                  ~description:
                                    "Its answers are kept across a client's \
                                     lives."
                                  ~type_:[ Boolean ] ~enum:[ Bool_literal true ]
                                  () );
                              ( "value",
                                Author.schema
                                  ~description:
                                    "A reference to the schema of its value."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "$ref",
                                        Author.schema
                                          ~description:
                                            "The $id of the schema of what its \
                                             cache holds for a key: a \
                                             component, or a member within \
                                             one."
                                          ~type_:[ String ]
                                          ~pattern:
                                            "^https://xynolog\\.org/protocol/[A-Z][A-Za-z]*\\.json(#(/properties/[a-z][A-Za-z]*)+)?$"
                                          () );
                                    ]
                                  ~required:[ "$ref" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "docs",
                                Author.schema
                                  ~description:"What it is, in prose."
                                  ~type_:[ String ] ~min_length:1 () );
                            ]
                          ~required:[ "name"; "asks"; "value"; "docs" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Reads"
                          ~description:
                            "A live query that reads a GET of the gateway's \
                             API."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"A query, by its name."
                                  ~type_:[ String ] ~pattern:"^[a-z][A-Za-z]*$"
                                  () );
                              ( "per",
                                Author.schema
                                  ~description:
                                    "What one is kept per; absent, the \
                                     knowledge base has one."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "resource";
                                      String_literal "annotation";
                                      String_literal "filters";
                                      String_literal "resource-filters";
                                      String_literal "conversation";
                                      String_literal "conversation-run";
                                    ]
                                  () );
                              ( "reads",
                                Author.schema
                                  ~description:
                                    "The GET of the gateway's API it reads."
                                  ~type_:[ String ] ~pattern:"^GET /[^ ]+$" ()
                              );
                              ( "persisted",
                                Author.schema
                                  ~description:
                                    "Its answers are kept across a client's \
                                     lives."
                                  ~type_:[ Boolean ] ~enum:[ Bool_literal true ]
                                  () );
                              ( "value",
                                Author.schema
                                  ~description:
                                    "A reference to the schema of its value."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "$ref",
                                        Author.schema
                                          ~description:
                                            "The $id of the schema of what its \
                                             cache holds for a key: a \
                                             component, or a member within \
                                             one."
                                          ~type_:[ String ]
                                          ~pattern:
                                            "^https://xynolog\\.org/protocol/[A-Z][A-Za-z]*\\.json(#(/properties/[a-z][A-Za-z]*)+)?$"
                                          () );
                                    ]
                                  ~required:[ "$ref" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "docs",
                                Author.schema
                                  ~description:"What it is, in prose."
                                  ~type_:[ String ] ~min_length:1 () );
                            ]
                          ~required:[ "name"; "reads"; "value"; "docs" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
           ( "refresh",
             Author.schema ~description:"A row per trigger." ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"On"
                          ~description:"A row for a channel's events."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "on",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Bus_registry.v
                                       "/properties/channels/items/oneOf/0/properties/channel")
                                  () );
                              ( "when",
                                Author.schema
                                  ~description:
                                    "Which of a channel's two ways of event \
                                     the row is for."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "enriched";
                                      String_literal "unenriched";
                                    ]
                                  () );
                              ( "reach",
                                Author.schema
                                  ~description:
                                    "Which keys the row reaches: the event's \
                                     subject, or every key held."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "subject";
                                      String_literal "held";
                                    ]
                                  () );
                              ( "names",
                                Author.schema
                                  ~description:
                                    "Where in the event a subject row finds \
                                     what it names."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "resource",
                                        Author.schema
                                          ~description:
                                            "A way into the event's payload: \
                                             the names of the members it \
                                             passes through and of its own, \
                                             joined by dots."
                                          ~type_:[ String ]
                                          ~pattern:
                                            "^[a-z][A-Za-z]*(\\.[a-z][A-Za-z]*)*$"
                                          () );
                                      ( "annotation",
                                        Author.schema
                                          ~description:
                                            "A way into the event's payload: \
                                             the names of the members it \
                                             passes through and of its own, \
                                             joined by dots."
                                          ~type_:[ String ]
                                          ~pattern:
                                            "^[a-z][A-Za-z]*(\\.[a-z][A-Za-z]*)*$"
                                          () );
                                      ( "conversation",
                                        Author.schema
                                          ~description:
                                            "A way into the event's payload: \
                                             the names of the members it \
                                             passes through and of its own, \
                                             joined by dots."
                                          ~type_:[ String ]
                                          ~pattern:
                                            "^[a-z][A-Za-z]*(\\.[a-z][A-Za-z]*)*$"
                                          () );
                                      ( "run",
                                        Author.schema
                                          ~description:
                                            "A way into the event's payload: \
                                             the names of the members it \
                                             passes through and of its own, \
                                             joined by dots."
                                          ~type_:[ String ]
                                          ~pattern:
                                            "^[a-z][A-Za-z]*(\\.[a-z][A-Za-z]*)*$"
                                          () );
                                    ]
                                  ~required:[]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "carries",
                                Author.schema
                                  ~description:
                                    "A way into the event's payload: the names \
                                     of the members it passes through and of \
                                     its own, joined by dots."
                                  ~type_:[ String ]
                                  ~pattern:
                                    "^[a-z][A-Za-z]*(\\.[a-z][A-Za-z]*)*$"
                                  () );
                              ( "refetches",
                                Author.schema
                                  ~description:"The queries asked again."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~description:"A query, by its name."
                                       ~type_:[ String ]
                                       ~pattern:"^[a-z][A-Za-z]*$" ())
                                  ~min_items:1 ~unique_items:true () );
                              ( "writes",
                                Author.schema
                                  ~description:
                                    "The queries whose new value the event \
                                     carries."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~description:"A query, by its name."
                                       ~type_:[ String ]
                                       ~pattern:"^[a-z][A-Za-z]*$" ())
                                  ~min_items:1 ~unique_items:true () );
                              ( "removes",
                                Author.schema
                                  ~description:
                                    "The queries whose entity the event says \
                                     is gone."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~description:"A query, by its name."
                                       ~type_:[ String ]
                                       ~pattern:"^[a-z][A-Za-z]*$" ())
                                  ~min_items:1 ~unique_items:true () );
                              ( "docs",
                                Author.schema
                                  ~description:"What it is, in prose."
                                  ~type_:[ String ] ~min_length:1 () );
                            ]
                          ~required:[ "on"; "docs" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Stream"
                          ~description:
                            "A row for what befalls the stream itself."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "stream",
                                Author.schema
                                  ~description:
                                    "`reopened`, the stream open again after a \
                                     drop; or `unreadable`, an event that \
                                     cannot be read."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "reopened";
                                      String_literal "unreadable";
                                    ]
                                  () );
                              ( "reach",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/refresh/items/oneOf/0/properties/reach")
                                  () );
                              ( "refetches",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/refresh/items/oneOf/0/properties/refetches")
                                  () );
                              ( "docs",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/refresh/items/oneOf/0/properties/docs")
                                  () );
                            ]
                          ~required:[ "stream"; "docs" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "queries"; "refresh" ]
       ~additional_properties:(Boolean_schema false) ())
