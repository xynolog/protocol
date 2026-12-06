open Xynolog_protocol_schema

let v =
  Author.component "JobStatusResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ("type", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ( "status",
             Author.schema ~type_:[ String ]
               ~enum:
                 [
                   String_literal "pending";
                   String_literal "running";
                   String_literal "complete";
                   String_literal "failed";
                   String_literal "cancelled";
                 ]
               () );
           ("userId", Author.schema ~ref_:(Author.ref User_id.v) ());
           ("created", Author.schema ~type_:[ String ] ());
           ("startedAt", Author.schema ~type_:[ String ] ());
           ("completedAt", Author.schema ~type_:[ String ] ());
           ("error", Author.schema ~type_:[ String ] ());
           ("failureClass", Author.schema ~ref_:(Author.ref Failure_class.v) ());
           ( "progress",
             Author.schema ~ref_:(Author.ref Job_stored_progress.v) () );
           ("result", Author.schema ~ref_:(Author.ref Job_stored_result.v) ());
         ]
       ~required:[ "jobId"; "type"; "status"; "userId"; "created" ]
       ())
