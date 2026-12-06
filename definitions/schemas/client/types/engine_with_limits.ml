open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "EngineWithLimits"
    (Author.schema ~title:"EngineWithLimits"
       ~description:
         "One of the knowledge base's engines as a client joins it: the entry \
          `browse:engines-result` names, with the inference limits the service \
          holding its credentials reported. A client asks each such service \
          for its limits; an engine no service reported has no `limits`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "engine",
             Author.schema
               ~ref_:(Author.ref_at Engine_entry.v "/properties/engine")
               () );
           ( "jobs",
             Author.schema
               ~ref_:(Author.ref_at Engine_entry.v "/properties/jobs")
               () );
           ("limits", Author.schema ~ref_:(Author.ref Inference_limits.v) ());
         ]
       ~required:[ "engine" ] ~additional_properties:(Boolean_schema false) ())
