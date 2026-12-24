open Xynolog_protocol_schema

let v =
  Author.component "JobCancelRequest"
    (Author.schema
       ~description:
         "Request to cancel one job, named by its id. A pending job is \
          cancelled immediately by the dispatcher. A running job is cancelled \
          only by the worker that holds it: the worker stops its work and \
          settles the job with `job:cancel` (JobCancelCommand). The queue is \
          never made to yank a running job out from under a live worker."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
         ]
       ~required:[ "jobId" ] ())
