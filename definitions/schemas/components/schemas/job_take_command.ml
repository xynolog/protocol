open Xynolog_protocol_schema

let v =
  Author.component "JobTakeCommand"
    (Author.schema
       ~description:
         "Take one job, by its id. It is the sender's from then on, for as \
          long as they like. Taking a job that one holds gives it again."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The emitter's verified DID, injected by the gateway. Clients \
                  do not set this."
               () );
           Instrument.on_command;
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ( "lastAttempt",
             Author.schema
               ~description:
                 "The last attempt at the job that is over, as the sender \
                  knows the job: its `lastAttempt.attempt`, and 0 where it has \
                  none. A job that waits is given only while that is so, so \
                  that a copy of this that comes late takes nothing."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "jobId"; "lastAttempt" ]
       ~additional_properties:(Boolean_schema false) ())
