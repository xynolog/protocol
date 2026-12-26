open Xynolog_protocol_schema

let v =
  Author.component "JobCancelRequest"
    (Author.schema
       ~description:
         "Ask for one job to be stopped, by its id. One that waits is \
          cancelled. One that is held stays with its holder, who is told of \
          this and says how it ended."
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
         ]
       ~required:[ "jobId" ] ~additional_properties:(Boolean_schema false) ())
