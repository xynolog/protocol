open Xynolog_protocol_schema

let v =
  Author.component "FailedJobConclusion"
    (Author.schema
       ~description:
         "The dispatcher's word that it concluded a job as failed itself, as a \
          `job:fail` would have. A running job whose worker had gone silent is \
          retried when its budget allows, and failed otherwise. A pending one \
          whose resource will not come to have what the job needs is failed."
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
               ~enum:[ String_literal "failed" ]
               () );
           ( "requester",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:Job_rule.requester () );
           ( "attempt",
             Author.schema
               ~description:
                 "Which attempt was concluded, 1-based: the job's `retryCount` \
                  before it, and one. Absent where the job was pending, and no \
                  worker had it."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "error",
             Author.schema
               ~description:
                 "One of the `errors` of \
                  definitions/tables/dispatcher/messages.ml."
               ~type_:[ String ] () );
           ("failureClass", Author.schema ~ref_:(Author.ref Failure_class.v) ());
           ( "willRetry",
             Author.schema
               ~description:
                 "Whether the job was put back to `pending` to be tried again, \
                  by the predicate a `job:fail` is judged by."
               ~type_:[ Boolean ] () );
         ]
       ~required:
         [
           "jobId";
           "jobType";
           "resourceId";
           "outcome";
           "requester";
           "error";
           "failureClass";
           "willRetry";
         ]
       ())
