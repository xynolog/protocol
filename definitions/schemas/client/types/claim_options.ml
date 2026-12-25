open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "ClaimOptions"
    (Author.schema ~title:"ClaimOptions"
       ~description:
         "What a worker's claiming of jobs is told: the jobs it takes, and how \
          long it waits for what it waits on. A wait left out is \
          definitions/tables/client/timing.ml's of the same name."
       ~type_:[ Object ]
       ~properties:
         [
           ( "accepts",
             Author.schema
               ~ref_:(Author.ref_at Job_claim_command.v "/properties/accepts")
               () );
           ( "jobClaimTimeoutMs",
             Author.schema
               ~description:
                 "How long it waits for the answer to one claim, in \
                  milliseconds."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "heldJobStallMs",
             Author.schema
               ~description:
                 "How long a held job may show no activity before it is called \
                  stalled, in milliseconds."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "heldJobStallCheckMs",
             Author.schema
               ~description:
                 "How often it looks at how long a held job has shown no \
                  activity, in milliseconds."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "markCommitTimeoutMs",
             Author.schema
               ~description:
                 "How long it waits for the record to acknowledge a commit of \
                  annotations before it sends the batch again, in \
                  milliseconds. A commit has twice this in all."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "markCommitAgainMs",
             Author.schema
               ~description:
                 "How long it waits before it sends a batch of annotations \
                  again, after a sending that failed otherwise than for want \
                  of time, in milliseconds."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "accepts" ] ~additional_properties:(Boolean_schema false) ())
