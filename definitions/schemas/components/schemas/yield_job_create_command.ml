open Xynolog_protocol_schema

let v =
  Author.component "YieldJobCreateCommand"
    (Author.schema
       ~description:
         "Create a `yield` job: make a resource from a gathered context. It \
          names no resource of its own: the job is about the resource its \
          context focuses on, which the Dispatcher reads from \
          `params.context.focus`."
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
           ( "jobType",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "yield" ] ()
           );
           ( "params",
             Author.schema ~ref_:(Author.ref Generation_job_params.v) () );
         ]
       ~required:[ "jobType"; "params" ]
       ~additional_properties:(Boolean_schema false) ())
