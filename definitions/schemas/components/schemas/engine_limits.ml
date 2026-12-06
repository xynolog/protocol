open Xynolog_protocol_schema

let v =
  Author.component "EngineLimits"
    (Author.schema ~description:"The discovered limits of one engine."
       ~type_:[ Object ]
       ~properties:
         [
           ("engine", Author.schema ~ref_:(Author.ref Engine.v) ());
           ("limits", Author.schema ~ref_:(Author.ref Inference_limits.v) ());
         ]
       ~required:[ "engine"; "limits" ]
       ~additional_properties:(Boolean_schema false) ())
