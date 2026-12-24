open Xynolog_protocol_schema

let v =
  Author.component "CancelledJobConclusion"
    (Author.schema
       ~description:
         "The dispatcher's word that it moved a job to `cancelled`: a pending \
          one on a `job:cancel-requested` or a `job:cancel`, or a running one \
          its worker stopped and confirmed with `job:cancel`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The dispatcher's service DID, injected by the /bus/emit \
                  gateway. Clients do not set this."
               () );
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ("jobType", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource the job is about." () );
           ( "outcome",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "cancelled" ]
               () );
           ( "requester",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The DID of the principal whose `job:create` created the job."
               () );
           ( "cancelledBy",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The cancelled record's `cancelledBy`: the DID of the \
                  principal who asked for the cancellation, or else of the \
                  worker whose `job:cancel` cancelled it."
               () );
         ]
       ~required:
         [
           "jobId";
           "jobType";
           "resourceId";
           "outcome";
           "requester";
           "cancelledBy";
         ]
       ())
