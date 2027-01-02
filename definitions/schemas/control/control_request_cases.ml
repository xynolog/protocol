open Xynolog_protocol_schema

let v =
  Author.table_schema "control" "request-cases"
    (Author.schema
       ~description:
         "definitions/tables/control/request_cases.ml: a line a client sends \
          the control API, and the answer it gets before any operation runs."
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
                        ( "name",
                          Author.schema ~description:"What the case is."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "line",
                          Author.schema
                            ~description:"The line the client sends."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "answer",
                          Author.schema
                            ~description:
                              "The answer: a result, or an error; null for a \
                               notification, which is never answered."
                            ~one_of:
                              [
                                Author.schema ~title:"Result"
                                  ~description:
                                    "A result, which holds to the method's \
                                     result schema."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "id",
                                        Author.schema
                                          ~ref_:(Author.ref Request_id.v) () );
                                      ( "result",
                                        Author.schema ~type_:[ Boolean ]
                                          ~enum:[ Bool_literal true ] () );
                                    ]
                                  ~required:[ "id"; "result" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Error"
                                  ~description:
                                    "An error, under the request's id, or null \
                                     where the line names no request."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "id",
                                        Author.schema
                                          ~any_of:
                                            [
                                              Author.schema
                                                ~ref_:(Author.ref Request_id.v)
                                                ();
                                              Author.schema ~type_:[ Null ] ();
                                            ]
                                          () );
                                      ( "error",
                                        Author.schema ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "code",
                                                Author.schema
                                                  ~description:
                                                    "The JSON-RPC error code."
                                                  ~type_:[ Integer ]
                                                  ~minimum:(-9007199254740991.)
                                                  ~maximum:9007199254740991. ()
                                              );
                                              ( "data",
                                                Author.schema
                                                  ~description:
                                                    "What the error's data \
                                                     says, of the members a \
                                                     case states: its faults \
                                                     by their pointers alone."
                                                  ~type_:[ Object ]
                                                  ~properties:
                                                    [
                                                      ( "code",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.ref_at
                                                               Error_data.v
                                                               "/properties/code")
                                                          () );
                                                      ( "retryable",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.ref_at
                                                               Error_data.v
                                                               "/properties/retryable")
                                                          () );
                                                      ( "fields",
                                                        Author.schema
                                                          ~description:
                                                            "The JSON pointers \
                                                             of the faults the \
                                                             data names, in \
                                                             any order."
                                                          ~type_:[ Array ]
                                                          ~items:
                                                            (Author.schema
                                                               ~ref_:
                                                                 (Author.ref_at
                                                                    Field_fault
                                                                    .v
                                                                    "/properties/field")
                                                               ())
                                                          ~min_items:1 () );
                                                      ( "supported",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.ref_at
                                                               Error_data.v
                                                               "/properties/supported")
                                                          () );
                                                      ( "mayStillRun",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.ref_at
                                                               Error_data.v
                                                               "/properties/mayStillRun")
                                                          () );
                                                    ]
                                                  ~required:
                                                    [ "code"; "retryable" ]
                                                  ~additional_properties:
                                                    (Boolean_schema false) () );
                                            ]
                                          ~required:[ "code" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                    ]
                                  ~required:[ "id"; "error" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                      ]
                    ~required:[ "name"; "line"; "answer" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
