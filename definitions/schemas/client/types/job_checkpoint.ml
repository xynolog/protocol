open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "JobCheckpoint"
    (Author.schema ~title:"JobCheckpoint"
       ~description:
         "What a held job states when it checkpoints (`job:checkpoint`, \
          contract/JOBS.md § Checkpoints): the units finished, and the \
          furthest each unit begun got."
       ~type_:[ Object ]
       ~properties:
         [
           ( "completedUnits",
             Author.schema
               ~ref_:
                 (Author.ref_at Job_checkpoint_command.v
                    "/properties/completedUnits")
               () );
           ( "unitCursors",
             Author.schema
               ~ref_:
                 (Author.ref_at Job_checkpoint_command.v
                    "/properties/unitCursors")
               () );
         ]
       ~required:[ "completedUnits" ]
       ~additional_properties:(Boolean_schema false) ())
