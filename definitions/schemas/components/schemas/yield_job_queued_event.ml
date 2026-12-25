open Xynolog_protocol_schema

let v =
  Author.component "YieldJobQueuedEvent"
    (Author.schema
       ~description:
         "What wakes workers for a pending `yield` job: what it is asked to \
          make, without its `context`."
       ~type_:[ Object ]
       ~properties:
         [
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ( "jobType",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "yield" ] ()
           );
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource the job is about." () );
           ( "userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The DID of the principal whose `job:create` created the job."
               () );
           ( "params",
             Author.schema ~ref_:(Author.ref Generation_job_request.v) () );
         ]
       ~required:[ "jobId"; "jobType"; "resourceId"; "userId"; "params" ]
       ())
