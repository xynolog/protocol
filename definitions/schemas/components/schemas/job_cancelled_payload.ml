open Xynolog_protocol_schema

let v =
  Author.component "JobCancelledPayload"
    (Author.schema
       ~description:
         "Payload for the job:cancelled domain event: the dispatcher's \
          `job:conclude` of a cancellation, recorded in the job's resource's \
          stream."
       ~type_:[ Object ]
       ~properties:
         [
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ("jobType", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ( "requester",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The DID of the principal whose `job:create` created the job."
               () );
           ( "cancelledBy",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The DID of the principal who asked for the cancellation, or \
                  else of the worker whose `job:cancel` cancelled the job."
               () );
         ]
       ~required:[ "jobId"; "jobType"; "requester"; "cancelledBy" ]
       ())
