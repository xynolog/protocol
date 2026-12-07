open Xynolog_protocol_schema

let v =
  Author.table_schema "worker" "parser-cases"
    (Author.schema
       ~description:
         "definitions/tables/worker/parser_cases.ml: a model's reply to one \
          call for items, and the items a worker reads from it or the failure \
          it is refused with."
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
                        Author.schema ~title:"Read"
                          ~description:"A reply that is read." ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "motivation",
                                Author.schema ~ref_:(Author.ref Motivation.v) ()
                              );
                              ( "text",
                                Author.schema
                                  ~description:"The text asked about."
                                  ~type_:[ String ] () );
                              ( "category",
                                Author.schema
                                  ~description:
                                    "The category the tagging call was for."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "entityType",
                                Author.schema
                                  ~description:
                                    "The entity type the linking call asked \
                                     for."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "reply",
                                Author.schema
                                  ~one_of:
                                    [
                                      Author.schema ~title:"Elements"
                                        ~description:
                                          "A reply that is a JSON array."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "elements",
                                              Author.schema
                                                ~description:
                                                  "The reply's array."
                                                ~type_:[ Array ]
                                                ~items:
                                                  (Author.schema
                                                     ~comment:
                                                       "An element of the \
                                                        reply's array, as the \
                                                        model wrote it: JSON."
                                                     ())
                                                () );
                                            ( "stopReason",
                                              Author.schema
                                                ~ref_:
                                                  (Author.ref_at
                                                     Worker_failure_class_cases
                                                     .v
                                                     "/properties/cases/items/properties/failure/oneOf/0/properties/stopReason")
                                                () );
                                          ]
                                        ~required:[ "elements"; "stopReason" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                      Author.schema ~title:"Text"
                                        ~description:"A reply that is text."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "text",
                                              Author.schema
                                                ~description:"The reply's text."
                                                ~type_:[ String ] () );
                                            ( "stopReason",
                                              Author.schema
                                                ~ref_:
                                                  (Author.ref_at
                                                     Worker_failure_class_cases
                                                     .v
                                                     "/properties/cases/items/properties/failure/oneOf/0/properties/stopReason")
                                                () );
                                          ]
                                        ~required:[ "text"; "stopReason" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                    ]
                                  () );
                              ( "count",
                                Author.schema
                                  ~one_of:
                                    [
                                      Author.schema
                                        ~ref_:
                                          (Author.local
                                             "/properties/cases/items/oneOf/0/properties/reply/oneOf/0")
                                        ();
                                      Author.schema
                                        ~ref_:
                                          (Author.local
                                             "/properties/cases/items/oneOf/0/properties/reply/oneOf/1")
                                        ();
                                      Author.schema ~title:"Fails"
                                        ~description:"A count call that fails."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "fails",
                                              Author.schema ~type_:[ Boolean ]
                                                ~enum:[ Bool_literal true ] ()
                                            );
                                          ]
                                        ~required:[ "fails" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                    ]
                                  () );
                              ( "countCalls",
                                Author.schema
                                  ~description:"How many count calls were made."
                                  ~type_:[ Integer ] ~minimum:0.
                                  ~maximum:9007199254740991. () );
                              ( "calls",
                                Author.schema
                                  ~description:
                                    "How many times the model was asked for \
                                     items."
                                  ~type_:[ Integer ] ~minimum:1.
                                  ~maximum:9007199254740991. () );
                              ( "read",
                                Author.schema
                                  ~description:"What the worker read."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "items",
                                        Author.schema
                                          ~description:
                                            "What the worker hands on."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~one_of:
                                                 [
                                                   Author.schema
                                                     ~title:"Passage"
                                                     ~description:
                                                       "A passage, anchored."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "exact",
                                                           Author.schema
                                                             ~description:
                                                               "The passage as \
                                                                the text has \
                                                                it."
                                                             ~type_:[ String ]
                                                             () );
                                                         ( "start",
                                                           Author.schema
                                                             ~description:
                                                               "Its start, in \
                                                                code points."
                                                             ~type_:[ Integer ]
                                                             ~minimum:0.
                                                             ~maximum:
                                                               9007199254740991.
                                                             () );
                                                         ( "end",
                                                           Author.schema
                                                             ~description:
                                                               "Its end, in \
                                                                code points."
                                                             ~type_:[ Integer ]
                                                             ~minimum:0.
                                                             ~maximum:
                                                               9007199254740991.
                                                             () );
                                                         ( "prefix",
                                                           Author.schema
                                                             ~description:
                                                               "The text \
                                                                before it."
                                                             ~type_:[ String ]
                                                             () );
                                                         ( "suffix",
                                                           Author.schema
                                                             ~description:
                                                               "The text after \
                                                                it."
                                                             ~type_:[ String ]
                                                             () );
                                                         ( "comment",
                                                           Author.schema
                                                             ~description:
                                                               "The comment, \
                                                                as written."
                                                             ~type_:[ String ]
                                                             () );
                                                         ( "assessment",
                                                           Author.schema
                                                             ~description:
                                                               "The \
                                                                assessment, as \
                                                                written."
                                                             ~type_:[ String ]
                                                             () );
                                                         ( "category",
                                                           Author.schema
                                                             ~description:
                                                               "The category \
                                                                the tagging \
                                                                call was for."
                                                             ~type_:[ String ]
                                                             () );
                                                       ]
                                                     ~required:
                                                       [
                                                         "exact"; "start"; "end";
                                                       ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                   Author.schema
                                                     ~title:"Mention"
                                                     ~description:
                                                       "A mention, not yet \
                                                        anchored."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "exact",
                                                           Author.schema
                                                             ~description:
                                                               "The mention as \
                                                                the model \
                                                                wrote it."
                                                             ~type_:[ String ]
                                                             () );
                                                         ( "entityType",
                                                           Author.schema
                                                             ~description:
                                                               "Its entity \
                                                                type."
                                                             ~type_:[ String ]
                                                             () );
                                                         ( "prefix",
                                                           Author.schema
                                                             ~description:
                                                               "The text \
                                                                before it, as \
                                                                the model \
                                                                wrote it."
                                                             ~type_:[ String ]
                                                             () );
                                                         ( "suffix",
                                                           Author.schema
                                                             ~description:
                                                               "The text after \
                                                                it, as the \
                                                                model wrote \
                                                                it."
                                                             ~type_:[ String ]
                                                             () );
                                                       ]
                                                     ~required:
                                                       [ "exact"; "entityType" ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ();
                                                 ]
                                               ())
                                          () );
                                      ( "dropped",
                                        Author.schema
                                          ~description:
                                            "The passages or mentions that \
                                             could not be anchored."
                                          ~type_:[ Integer ] ~minimum:0.
                                          ~maximum:9007199254740991. () );
                                      ( "counted",
                                        Author.schema
                                          ~description:
                                            "The count of each piece whose \
                                             items were accepted."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Integer ]
                                               ~minimum:0.
                                               ~maximum:9007199254740991. ())
                                          () );
                                      ( "unchecked",
                                        Author.schema
                                          ~description:
                                            "The pieces whose check did not \
                                             run."
                                          ~type_:[ Integer ] ~minimum:0.
                                          ~maximum:9007199254740991. () );
                                      ( "underReported",
                                        Author.schema
                                          ~description:
                                            "The verdict of each collapse \
                                             accepted."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Worker_failure_class_cases.v
                                                    "/properties/cases/items/properties/failure/oneOf/0/properties/verdict")
                                               ())
                                          () );
                                    ]
                                  ~required:[ "items"; "dropped" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "motivation";
                              "text";
                              "reply";
                              "calls";
                              "read";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Refused"
                          ~description:"A reply that is refused."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "motivation",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/motivation")
                                  () );
                              ( "text",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/text")
                                  () );
                              ( "category",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/category")
                                  () );
                              ( "entityType",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/entityType")
                                  () );
                              ( "reply",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/reply")
                                  () );
                              ( "count",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/count")
                                  () );
                              ( "countCalls",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/countCalls")
                                  () );
                              ( "calls",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/calls")
                                  () );
                              ( "refused",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Worker_failure_class_cases.v
                                       "/properties/cases/items/properties/failure/oneOf/0")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "motivation";
                              "text";
                              "reply";
                              "calls";
                              "refused";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
