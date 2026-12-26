open Xynolog_protocol_schema

let made =
  ( "made",
    Author.schema ~ref_:(Author.ref Job_made.v)
      ~description:
        "What was made for the job, by the record. Absent when a job that \
         makes a resource or a text made none."
      () )

let v =
  Author.component "JobComplete"
    (Author.schema ~description:"A job that is done, by its holder's word."
       ~type_:[ Object ]
       ~properties:
         (Job_pending.in_state "complete"
         @ Job_running.attempted
         @ [
             ( "completedAt",
               Author.schema
                 ~description:"When it ended, as an ISO 8601 timestamp."
                 ~type_:[ String ] () );
             Job_running.cancel_requested;
             made;
             ( "result",
               Author.schema ~ref_:(Author.ref Job_result.v)
                 ~description:
                   "The holder's own account of the work. Absent when they \
                    gave none."
                 () );
           ])
       ~required:
         ([ "status"; "metadata"; "params" ]
         @ Job_running.names @ [ "completedAt" ])
       ~additional_properties:(Boolean_schema false) ())
