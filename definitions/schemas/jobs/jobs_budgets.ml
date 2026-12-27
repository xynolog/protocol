open Xynolog_protocol_schema

let v =
  Author.table_schema "jobs" "budgets"
    (Author.schema
       ~description:
         "definitions/tables/jobs/budgets.ml: the retry budget of each kind of \
          job."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "budgets",
             Author.schema ~description:"One row for each kind of job."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "jobType",
                          Author.schema ~ref_:(Author.ref Job_type.v) () );
                        Job_yield.beside_job_type;
                        ( "maxRetries",
                          Author.schema
                            ~description:
                              "How many times a failed attempt of a job of \
                               this kind may be retried: its record's \
                               `metadata.maxRetries`."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                      ]
                    ~required:[ "jobType"; "maxRetries" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "budgets" ]
       ~additional_properties:(Boolean_schema false) ())
