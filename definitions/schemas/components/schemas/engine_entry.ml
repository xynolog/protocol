open Xynolog_protocol_schema

let v =
  Author.component "EngineEntry"
    (Author.schema
       ~description:
         "One of the knowledge base's engines: a provider and a model its \
          Inference document names. An engine is not a principal: whoever \
          takes a job does it, under their own account, and names on each \
          write the engine they used, if any. Who takes which jobs, and with \
          what engine, the dispatcher says (`job:workers-requested`)."
       ~type_:[ Object ]
       ~properties:[ ("engine", Author.schema ~ref_:(Author.ref Engine.v) ()) ]
       ~required:[ "engine" ] ~additional_properties:(Boolean_schema false) ())
