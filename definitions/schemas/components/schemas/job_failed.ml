open Xynolog_protocol_schema

let v =
  Author.component "JobFailed"
    (Author.schema
       ~description:
         "A job that failed and is not tried again. One that nobody took is \
          one whose resource the knowledge base does not have."
       ~type_:[ Object ]
       ~properties:
         (Job_pending.in_state "failed"
         @ Job_running.attempted
         @ [
             ( "completedAt",
               Author.schema
                 ~description:"When it failed, as an ISO 8601 timestamp."
                 ~type_:[ String ] () );
             Job_running.cancel_requested;
             Job_complete.made;
             ("error", Author.schema ~ref_:(Author.ref Job_error.v) ());
             ( "failureClass",
               Author.schema ~ref_:(Author.ref Failure_class.v) () );
           ])
       ~required:[ "status"; "metadata"; "params"; "completedAt"; "error" ]
       ~one_of:Job_running.attempted_or_not
       ~additional_properties:(Boolean_schema false) ())
