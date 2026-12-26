open Xynolog_protocol_schema

let v =
  Author.table_schema "jobs" "needs"
    (Author.schema
       ~description:
         "definitions/tables/jobs/needs.ml: what each kind of job needs before \
          a worker is handed it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "needs",
             Author.schema ~description:"One row for each kind of job."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "jobType",
                          Author.schema ~ref_:(Author.ref Job_type.v) () );
                        Yielded.beside_job_type;
                        ( "of",
                          Author.schema
                            ~description:
                              "What the job's resource must have. Empty where \
                               the job needs nothing."
                            ~type_:[ Array ] ~items:Dispatcher_rules.exists ()
                        );
                      ]
                    ~required:[ "jobType"; "of" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "needs" ]
       ~additional_properties:(Boolean_schema false) ())
