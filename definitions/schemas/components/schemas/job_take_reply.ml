open Xynolog_protocol_schema

let v =
  Author.component "JobTakeReply"
    (Author.schema
       ~description:
         "The answer to whoever takes a job by its id. `accepted` says that \
          they hold it. If they do not, the job says who does, whom it was \
          asked of, or how it ended, and nothing stands beside it."
       ~type_:[ Object ]
       ~properties:
         [
           Job_reply.accepted;
           Job_reply.job;
           ( "context",
             Author.schema
               ~ref_:(Author.ref Gathered_context.v)
               ~description:
                 "What a job that yields a resource is to make it from. On \
                  such a job, and on no other."
               () );
           ( "made",
             Author.schema ~ref_:(Author.ref Job_made.v)
               ~description:
                 "What was made for the job so far, for a holder who takes it \
                  again. Absent when that is nothing."
               () );
         ]
       ~required:[ "accepted"; "job" ]
       ~additional_properties:(Boolean_schema false) ())
