open Xynolog_protocol_schema

let v =
  Author.component "JobRecord"
    (Author.schema
       ~description:
         "One job as the queue stores it: the job, and when it last showed \
          life. The dead-worker sweep reads `lastProgressAt`: a running job \
          whose worker has reported nothing for the configured interval is \
          presumed dead. Where the queue keeps these records is the job \
          storage layout, definitions/tables/jobs/storage.ml."
       ~type_:[ Object ]
       ~properties:
         [
           ("job", Author.schema ~ref_:(Author.ref Job.v) ());
           ( "lastProgressAt",
             Author.schema
               ~description:
                 "When the job was created, claimed, checkpointed or last \
                  reported progress, as an ISO 8601 timestamp."
               ~type_:[ String ] () );
         ]
       ~required:[ "job"; "lastProgressAt" ]
       ~additional_properties:(Boolean_schema false) ())
