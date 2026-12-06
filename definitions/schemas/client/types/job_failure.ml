open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "JobFailure"
    (Author.schema ~title:"JobFailure"
       ~description:
         "What a held job's failure states beside its error (`job:fail`): what \
          it had reached, and the failure's class when the worker knows it. \
          What its commits observed is the held job's own to state."
       ~type_:[ Object ]
       ~properties:
         [
           ( "completedUnits",
             Author.schema
               ~ref_:
                 (Author.ref_at Job_fail_command.v "/properties/completedUnits")
               () );
           ( "unitCursors",
             Author.schema
               ~ref_:
                 (Author.ref_at Job_fail_command.v "/properties/unitCursors")
               () );
           ( "failureClass",
             Author.schema
               ~ref_:
                 (Author.ref_at Job_fail_command.v "/properties/failureClass")
               () );
         ]
       ~additional_properties:(Boolean_schema false) ())
