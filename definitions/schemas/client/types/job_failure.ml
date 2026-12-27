open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "JobFailure"
    (Author.schema ~title:"JobFailure"
       ~description:
         "What an attempt that failed states beside its error: what it had \
          reached, and the failure's class when its holder knows it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "completedUnits",
             Author.schema
               ~ref_:
                 (Author.ref_at Failed_job_settle_command.v
                    "/properties/completedUnits")
               () );
           ( "unitCursors",
             Author.schema
               ~ref_:
                 (Author.ref_at Failed_job_settle_command.v
                    "/properties/unitCursors")
               () );
           ( "failureClass",
             Author.schema
               ~ref_:
                 (Author.ref_at Failed_job_settle_command.v
                    "/properties/failureClass")
               () );
         ]
       ~additional_properties:(Boolean_schema false) ())
