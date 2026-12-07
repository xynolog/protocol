open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "score-cases"
    (Author.schema
       ~description:
         "definitions/tables/librarian/score_cases.ml: a reference search's \
          request, what each source it reads answers, and the candidates in \
          order with their scores and reasons; or its failure."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"Results"
                          ~description:
                            "A search answered on `match:search-results`."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "now",
                                Author.schema
                                  ~description:
                                    "The moment the search is made, which \
                                     recency is counted from."
                                  ~type_:[ String ] () );
                              ( "request",
                                Author.schema
                                  ~ref_:(Author.ref Match_search_request.v)
                                  () );
                              ( "resources",
                                Author.schema
                                  ~description:
                                    "The description of each resource the case \
                                     names."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~ref_:(Author.ref Resource_descriptor.v)
                                       ())
                                  () );
                              ( "graph",
                                Author.schema
                                  ~description:"What the graph answers."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "byName",
                                        Author.schema
                                          ~description:
                                            "What the graph's listing by name \
                                             answers."
                                          ~one_of:
                                            [
                                              Author.schema
                                                ~description:
                                                  "The ids it answers, in \
                                                   order."
                                                ~type_:[ Array ]
                                                ~items:
                                                  (Author.schema
                                                     ~ref_:
                                                       (Author.ref Resource_id.v)
                                                     ())
                                                ();
                                              Author.schema
                                                ~description:
                                                  "The listing fails."
                                                ~type_:[ Object ]
                                                ~properties:
                                                  [
                                                    ( "fails",
                                                      Author.schema
                                                        ~description:
                                                          "The failure's \
                                                           message."
                                                        ~type_:[ String ] () );
                                                  ]
                                                ~required:[ "fails" ]
                                                ~additional_properties:
                                                  (Boolean_schema false) ();
                                            ]
                                          () );
                                      ( "byEntityType",
                                        Author.schema
                                          ~description:
                                            "What the graph's listing by \
                                             entity type answers, in order."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               ())
                                          () );
                                      ( "byId",
                                        Author.schema
                                          ~description:
                                            "For each id the graph is asked to \
                                             describe, whether the description \
                                             is held or absent, or that the \
                                             read fails."
                                          ~type_:[ Object ]
                                          ~additional_properties:
                                            (Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal "held";
                                                   String_literal "absent";
                                                   String_literal "fails";
                                                 ]
                                               ())
                                          () );
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "vectors",
                                Author.schema
                                  ~description:"What the vector index answers."
                                  ~one_of:
                                    [
                                      Author.schema ~title:"Hits"
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "hits",
                                              Author.schema
                                                ~description:
                                                  "The hits, in the order the \
                                                   index answers them."
                                                ~type_:[ Array ]
                                                ~items:
                                                  (Author.schema
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "resourceId",
                                                           Author.schema
                                                             ~ref_:
                                                               (Author.ref
                                                                  Resource_id.v)
                                                             () );
                                                         ( "score",
                                                           Author.schema
                                                             ~ref_:
                                                               (Author.ref_at
                                                                  Vectors_store_cases
                                                                  .v
                                                                  "/properties/cases/items/properties/reads/items/oneOf/0/properties/answers/items/properties/score")
                                                             () );
                                                       ]
                                                     ~required:
                                                       [ "resourceId"; "score" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ())
                                                () );
                                          ]
                                        ~required:[ "hits" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                      Author.schema ~title:"Fails"
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "fails",
                                              Author.schema
                                                ~description:"The index fails."
                                                ~type_:[ Boolean ]
                                                ~enum:[ Bool_literal true ] ()
                                            );
                                          ]
                                        ~required:[ "fails" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                    ]
                                  () );
                              ( "term",
                                Author.schema
                                  ~description:
                                    "The search term the sources are asked \
                                     with."
                                  ~type_:[ String ] () );
                              ( "views",
                                Author.schema
                                  ~description:
                                    "For each id the view store is asked for, \
                                     whether the view is held or absent."
                                  ~type_:[ Object ]
                                  ~additional_properties:
                                    (Author.schema ~type_:[ String ]
                                       ~enum:
                                         [
                                           String_literal "held";
                                           String_literal "absent";
                                         ]
                                       ())
                                  () );
                              ( "model",
                                Author.schema
                                  ~description:
                                    "What the model is shown and answers."
                                  ~one_of:
                                    [
                                      Author.schema ~title:"Answers"
                                        ~description:"The model answers."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "shown",
                                              Author.schema
                                                ~description:
                                                  "The ids of the candidates \
                                                   it is asked to score, in \
                                                   the order they are numbered \
                                                   from 1."
                                                ~type_:[ Array ]
                                                ~items:
                                                  (Author.schema
                                                     ~ref_:
                                                       (Author.ref Resource_id.v)
                                                     ())
                                                () );
                                            ( "answers",
                                              Author.schema
                                                ~description:
                                                  "The elements it answers."
                                                ~type_:[ Array ]
                                                ~items:
                                                  (Author.schema
                                                     ~ref_:
                                                       (Author.ref
                                                          Librarian_prompt_score
                                                          .v)
                                                     ())
                                                () );
                                          ]
                                        ~required:[ "shown"; "answers" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                      Author.schema ~title:"Fails"
                                        ~description:"The model fails."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "shown",
                                              Author.schema
                                                ~ref_:
                                                  (Author.local
                                                     "/properties/cases/items/oneOf/0/properties/model/oneOf/0/properties/shown")
                                                () );
                                            ( "fails",
                                              Author.schema
                                                ~description:
                                                  "The model does not answer."
                                                ~type_:[ Boolean ]
                                                ~enum:[ Bool_literal true ] ()
                                            );
                                          ]
                                        ~required:[ "shown"; "fails" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                    ]
                                  () );
                              ( "results",
                                Author.schema
                                  ~description:
                                    "The candidates of `match:search-results`, \
                                     in order: each its id, score and reason."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "id",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "score",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Scored_resource.v
                                                    "/allOf/1/properties/score")
                                               () );
                                           ( "matchReason",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Scored_resource.v
                                                    "/allOf/1/properties/matchReason")
                                               () );
                                         ]
                                       ~required:
                                         [ "id"; "score"; "matchReason" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "now";
                              "request";
                              "resources";
                              "graph";
                              "term";
                              "results";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Failed"
                          ~description:
                            "A search answered on `match:search-failed`."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "now",
                                Author.schema
                                  ~description:
                                    "The moment the search is made, which \
                                     recency is counted from."
                                  ~type_:[ String ] () );
                              ( "request",
                                Author.schema
                                  ~ref_:(Author.ref Match_search_request.v)
                                  () );
                              ( "resources",
                                Author.schema
                                  ~description:
                                    "The description of each resource the case \
                                     names."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~ref_:(Author.ref Resource_descriptor.v)
                                       ())
                                  () );
                              ( "graph",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/graph")
                                  () );
                              ( "vectors",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/vectors")
                                  () );
                              ( "failed",
                                Author.schema
                                  ~description:
                                    "The message of `match:search-failed`."
                                  ~type_:[ String ] () );
                            ]
                          ~required:
                            [
                              "why";
                              "now";
                              "request";
                              "resources";
                              "graph";
                              "failed";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
