open Xynolog_protocol_schema

let v =
  Author.component "JobRunning"
    (Author.schema
       ~description:"A job a worker has claimed and not yet concluded."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "running" ]
               () );
           ("metadata", Author.schema ~ref_:(Author.ref Job_metadata.v) ());
           ("params", Author.schema ~ref_:(Author.ref Job_params.v) ());
           ( "startedAt",
             Author.schema
               ~description:
                 "When the claim that holds it was made, as an ISO 8601 \
                  timestamp."
               ~type_:[ String ] () );
           ( "progress",
             Author.schema ~ref_:(Author.ref Job_stored_progress.v) () );
           ( "cancelRequestedBy",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The DID of the principal whose `job:cancel-requested` the \
                  dispatcher accepted for this job, the first such: its worker \
                  is asked to stop. Absent while no cancellation has been \
                  asked for."
               () );
         ]
       ~required:[ "status"; "metadata"; "params"; "startedAt"; "progress" ]
       ~additional_properties:(Boolean_schema false) ())
