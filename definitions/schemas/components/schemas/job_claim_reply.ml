open Xynolog_protocol_schema

let v =
  Author.component "JobClaimReply"
    (Author.schema
       ~description:
         "The answer to a claim: a job, which the worker holds from now on."
       ~type_:[ Object ]
       ~properties:
         [
           ("job", Author.schema ~ref_:(Author.ref Job_running.v) ());
           ( "context",
             Author.schema
               ~ref_:(Author.ref Gathered_context.v)
               ~description:
                 "What a job that yields a resource is to make it from. On \
                  such a job, and on no other."
               () );
         ]
       ~required:[ "job" ] ~additional_properties:(Boolean_schema false) ())
