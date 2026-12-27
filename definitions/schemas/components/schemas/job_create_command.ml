open Xynolog_protocol_schema

let v =
  Author.component "JobCreateCommand"
    (Author.schema
       ~description:
         "Ask for a job. It is for whoever sends this. Its id comes from them, \
          the job's resource and `key`, so an ask that is sent twice is one \
          job."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The emitter's verified DID, injected by the gateway. Clients \
                  do not set this."
               () );
           ( "key",
             Author.schema
               ~description:
                 "What tells this ask from every other of the same person for \
                  the same resource. Their client makes one for each ask, and \
                  sends the same one again when it has no answer."
               ~type_:[ String ] ~pattern:"^[A-Za-z0-9_-]{1,64}$" () );
           ( "askedOf",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:Job_metadata.asked_of () );
           ( "job",
             Author.schema
               ~ref_:(Author.ref Job_description.v)
               ~description:"What is asked for." () );
         ]
       ~required:[ "key"; "job" ] ~additional_properties:(Boolean_schema false)
       ())
