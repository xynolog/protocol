open Xynolog_protocol_schema

let v =
  Author.component "YieldJobDone"
    (Author.schema
       ~description:
         "What a `yield` job reports when it has made its resource. The worker \
          creates the resource first (the create round trip returns its id), \
          then emits job:complete carrying it, so resourceId is always present \
          on the wire."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "ID of the generated resource, obtained by the worker from \
                  the create round-trip before job:complete is emitted"
               () );
           ( "resourceName",
             Author.schema ~description:"Name of the generated resource"
               ~type_:[ String ] () );
           ( "truncated",
             Author.schema
               ~description:
                 "True when the model stopped at the maxTokens ceiling — the \
                  artifact is cut off, not complete. Derived at the producer \
                  from the provider's stopReason ('max_tokens' → true); \
                  required because the worker always knows."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "resourceId"; "resourceName"; "truncated" ]
       ~additional_properties:(Boolean_schema false) ())
