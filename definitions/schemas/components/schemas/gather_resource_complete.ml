open Xynolog_protocol_schema

let v =
  Author.component "GatherResourceComplete"
    (Author.schema
       ~description:
         "Completion payload emitted on the gather:resource-complete bus \
          channel when resource context gathering finishes."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "Branded ResourceId of the resource whose context was gathered"
               () );
           ( "response",
             Author.schema
               ~ref_:(Author.ref Gathered_context.v)
               ~description:
                 "The gathered resource context (unified GatheredContext, \
                  focus.kind:'resource')"
               () );
         ]
       ~required:[ "resourceId"; "response" ]
       ())
