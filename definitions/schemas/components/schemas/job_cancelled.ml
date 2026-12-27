open Xynolog_protocol_schema

let v =
  Author.component "JobCancelled"
    (Author.schema
       ~description:
         "A job that stopped because somebody asked: before anybody took it, \
          or once its holder let go of it. Who stopped is its `holder`, and \
          who asked is in `cancelRequested`."
       ~type_:[ Object ]
       ~properties:
         (Job_pending.in_state "cancelled"
         @ Job_running.attempted
         @ [
             ( "completedAt",
               Author.schema
                 ~description:"When it stopped, as an ISO 8601 timestamp."
                 ~type_:[ String ] () );
             Job_running.cancel_requested;
             Job_complete.made;
           ])
       ~required:
         [ "status"; "metadata"; "params"; "completedAt"; "cancelRequested" ]
       ~one_of:Job_running.attempted_or_not
       ~additional_properties:(Boolean_schema false) ())
