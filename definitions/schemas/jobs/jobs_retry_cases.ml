open Xynolog_protocol_schema

let flag description =
  Author.schema ~description ~type_:[ Boolean ] ~enum:[ Bool_literal true ] ()

let v =
  Author.table_schema "jobs" "retry-cases"
    (Author.schema
       ~description:
         "definitions/tables/jobs/retry_cases.ml: whether a failed attempt is \
          retried."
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
                        ( "retryCount",
                          Author.schema
                            ~description:
                              "The record's retry count before the failure is \
                               applied."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "maxRetries",
                          Author.schema ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "failureClass",
                          Author.schema ~ref_:(Author.ref Failure_class.v) () );
                        ( "stopAsked",
                          flag
                            "Stated where somebody has asked for the job to be \
                             stopped." );
                        ( "resourceMade",
                          flag
                            "Stated where the record has the resource the job \
                             makes." );
                        ("retries", Author.schema ~type_:[ Boolean ] ());
                      ]
                    ~required:[ "why"; "retryCount"; "maxRetries"; "retries" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
