open Xynolog_protocol_schema

let v =
  Author.table_schema "worker" "failure-class-cases"
    (Author.schema
       ~description:
         "definitions/tables/worker/failure_class_cases.ml: a job's failure, \
          described as data, and the class a worker reports for it."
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
                        ( "failure",
                          Author.schema
                            ~description:
                              "What was thrown, described as data: a failure \
                               object, or a string or null, which are no \
                               failure object."
                            ~one_of:
                              [
                                Author.schema
                                  ~description:
                                    "A failure object: whichever of these it \
                                     has."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "name",
                                        Author.schema
                                          ~description:
                                            "The failure's name: one the \
                                             worker or its inference drivers \
                                             declare."
                                          ~type_:[ String ]
                                          ~pattern:"^([A-Z][A-Za-z]*)?Error$" ()
                                      );
                                      ( "stopReason",
                                        Author.schema
                                          ~description:
                                            "The stop reason of the reply that \
                                             could not be read."
                                          ~type_:[ String ] ~pattern:"^[a-z_]+$"
                                          () );
                                      ( "aborted",
                                        Author.schema ~type_:[ Boolean ]
                                          ~enum:[ Bool_literal true ] () );
                                      ( "status",
                                        Author.schema
                                          ~one_of:
                                            [
                                              Author.schema
                                                ~ref_:(Author.ref Http_status.v)
                                                ~description:
                                                  "The HTTP status the failure \
                                                   carries."
                                                ();
                                              Author.schema
                                                ~description:
                                                  "A status written as text, \
                                                   which is no status."
                                                ~type_:[ String ] ();
                                            ]
                                          () );
                                      ( "salvage",
                                        Author.schema
                                          ~description:
                                            "What a YieldCollapseError's reply \
                                             did find."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                      ( "verdict",
                                        Author.schema
                                          ~description:
                                            "A yield collapse's verdict."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "found",
                                                Author.schema
                                                  ~description:
                                                    "The items the reply found."
                                                  ~type_:[ Integer ] ~minimum:0.
                                                  ~maximum:9007199254740991. ()
                                              );
                                              ( "counted",
                                                Author.schema
                                                  ~description:
                                                    "The mentions the count \
                                                     call counted."
                                                  ~type_:[ Integer ] ~minimum:0.
                                                  ~maximum:9007199254740991. ()
                                              );
                                              ( "pieceChars",
                                                Author.schema
                                                  ~description:
                                                    "The piece's length, in \
                                                     code points."
                                                  ~type_:[ Integer ] ~minimum:0.
                                                  ~maximum:9007199254740991. ()
                                              );
                                            ]
                                          ~required:
                                            [ "found"; "counted"; "pieceChars" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                    ]
                                  ~required:[]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema
                                  ~description:"Something thrown that is text."
                                  ~type_:[ String ] ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "failureClass",
                          Author.schema
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:(Author.ref Failure_class.v)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                      ]
                    ~required:[ "why"; "failure"; "failureClass" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
