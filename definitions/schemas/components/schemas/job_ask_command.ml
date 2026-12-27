open Xynolog_protocol_schema

let v =
  Author.component "JobAskCommand"
    (Author.schema
       ~description:
         "Have the queue hold a job that a rule asks for. Only a service may \
          send it. The job is not the sender's: `requester` is whom it is for, \
          and `rule` says that they did not ask for it. The sender gives the \
          job its id, so an ask that is sent twice is one job: where the queue \
          has a job of that id, however it stands, nothing is changed."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The emitter's verified DID, injected by the gateway. Clients \
                  do not set this."
               () );
           ( "_roles",
             Author.schema
               ~description:
                 "The emitter's roles, injected by the gateway when it has \
                  any. Clients do not set this."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "jobId",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:
                 "The id the job is to have, which its sender derives from \
                  what is asked for (definitions/tables/steward/id_cases.ml)."
               () );
           ( "requester",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:Job_rule.requester () );
           ( "rule",
             Author.schema ~ref_:(Author.ref Job_rule.v)
               ~description:"The rule that asks for the job." () );
           ( "job",
             Author.schema
               ~ref_:(Author.ref Job_create_command.v)
               ~description:
                 "What is asked for, as the `job:create` for it would say it. \
                  What it says of an emitter is not read."
               () );
         ]
       ~required:[ "jobId"; "requester"; "rule"; "job" ]
       ~additional_properties:(Boolean_schema false) ())
