open Xynolog_protocol_schema

let choices description =
  Author.schema ~description ~type_:[ Array ]
    ~items:
      (Author.schema ~type_:[ Object ]
         ~properties:
           [
             ( "value",
               Author.schema ~description:"What the job states."
                 ~type_:[ String ] ~pattern:"^[a-z]+$" () );
             ( "label",
               Author.schema
                 ~description:"What a client calls it, where it offers it."
                 ~type_:[ String ] ~min_length:1 () );
             ( "asks",
               Author.schema
                 ~description:"What the model is asked for, in prose."
                 ~type_:[ String ] ~min_length:1 () );
           ]
         ~required:[ "value"; "label"; "asks" ]
         ~additional_properties:(Boolean_schema false) ())
    ~min_items:1 ()

let v =
  Author.table_schema "worker" "generation-choices"
    (Author.schema
       ~description:
         "definitions/tables/worker/generation_choices.ml: the values of a \
          generation's `task` and `structure` a worker has words of its own \
          for."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "tasks",
             choices "The values of GenerationJobRequest's `task`, in order." );
           ( "unsetTask",
             Author.schema
               ~description:
                 "The one of `tasks` a job that states no `task` is given."
               ~type_:[ String ] ~pattern:"^[a-z]+$" () );
           ( "structures",
             choices
               "The values of GenerationJobRequest's `structure`, in order. A \
                job that states none is asked for none." );
         ]
       ~required:[ "$comment"; "tasks"; "unsetTask"; "structures" ]
       ~additional_properties:(Boolean_schema false) ())
