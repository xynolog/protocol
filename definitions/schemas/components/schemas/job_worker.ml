open Xynolog_protocol_schema

let v =
  Author.component "JobWorker"
    (Author.schema
       ~description:
         "One of the things an account runs that take jobs: what it takes, and \
          what it does them with."
       ~type_:[ Object ]
       ~properties:
         [
           ( "id",
             Author.schema
               ~ref_:(Author.ref Job_worker_id.v)
               ~description:
                 "By which it claims. Absent: it takes no job now, as when its \
                  program has stopped, and what stands here is what it takes \
                  when it does."
               () );
           ( "accepts",
             Author.schema
               ~description:
                 "The jobs it takes: each that matches any one of these."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Job_filter.v) ())
               ~min_items:1 ~max_items:64 () );
           ( "engine",
             Author.schema ~ref_:(Author.ref Engine.v)
               ~description:
                 "The provider and the model it does them with. Absent for one \
                  that uses no model."
               () );
           ( "limits",
             Author.schema
               ~ref_:(Author.ref Inference_limits.v)
               ~description:
                 "What that model takes and writes at most. Absent while its \
                  provider has not said."
               () );
         ]
       ~required:[ "accepts" ] ~additional_properties:(Boolean_schema false) ())
