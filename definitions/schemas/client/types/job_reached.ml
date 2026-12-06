open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "JobReached"
    (Author.schema ~title:"JobReached"
       ~description:
         "What a held job that stops on a cancellation states it had reached \
          (`job:cancel`): the units finished, and the furthest each unit begun \
          got."
       ~type_:[ Object ]
       ~properties:
         [
           ( "completedUnits",
             Author.schema
               ~ref_:
                 (Author.ref_at Job_cancel_command.v
                    "/properties/completedUnits")
               () );
           ( "unitCursors",
             Author.schema
               ~ref_:
                 (Author.ref_at Job_cancel_command.v "/properties/unitCursors")
               () );
         ]
       ~additional_properties:(Boolean_schema false) ())
