open Xynolog_protocol_schema

let v =
  Author.table_schema "bus" "answer-cases"
    (Author.schema
       ~description:
         "definitions/tables/bus/answer_cases.ml: what a service's answer to \
          one request of an operation sends, for the frame its transport \
          carried and what its handler does."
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
                        ( "operation",
                          Author.schema ~ref_:(Author.ref Operation_name.v) ()
                        );
                        ( "frame",
                          Author.schema ~ref_:(Author.ref Bus_frame.v)
                            ~description:
                              "What the transport carried on the operation's \
                               request channel, which the runner reads as that \
                               channel's (`heard`) and answers."
                            () );
                        ( "handled",
                          Author.schema
                            ~description:
                              "What the handler does when it is handed the \
                               request. Left out, it is never handed it."
                            ~one_of:
                              [
                                Author.schema ~title:"Answers" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "answers",
                                        Author.schema
                                          ~comment:
                                            "What it answers with: the \
                                             operation's result, JSON as it is \
                                             given."
                                          () );
                                    ]
                                  ~required:[ "answers" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Fails" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "fails",
                                        Author.schema
                                          ~ref_:(Author.ref Command_error.v)
                                          ~description:
                                            "The CommandError it fails with."
                                          () );
                                    ]
                                  ~required:[ "fails" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Raises" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "raises",
                                        Author.schema
                                          ~description:
                                            "The message of an error of its \
                                             language's own, which is no \
                                             CommandError, that it fails with."
                                          ~type_:[ String ] ~min_length:1 () );
                                    ]
                                  ~required:[ "raises" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                              ]
                            () );
                        ( "sends",
                          Author.schema
                            ~description:
                              "The frame the answer sends: its channel, its \
                               payload and the request's correlation id, and \
                               no scope; or null when it sends nothing."
                            ~any_of:
                              [
                                Author.schema ~ref_:(Author.ref Bus_frame.v) ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                      ]
                    ~required:[ "why"; "operation"; "frame"; "sends" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
