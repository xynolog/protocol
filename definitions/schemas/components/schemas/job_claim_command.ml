open Xynolog_protocol_schema

let v =
  Author.component "JobClaimCommand"
    (Author.schema
       ~description:
         "One of the sender's workers asks for the next job it takes. What it \
          takes is in the account's registration, and a worker that is not in \
          it is given none. A worker that holds a job is given that one again."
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
           ( "worker",
             Author.schema
               ~ref_:(Author.ref Job_worker_id.v)
               ~description:"The worker's id, as the account registered it." ()
           );
         ]
       ~required:[ "worker" ] ~additional_properties:(Boolean_schema false) ())
