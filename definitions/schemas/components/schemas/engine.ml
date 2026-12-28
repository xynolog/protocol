open Xynolog_protocol_schema

let v =
  Author.component "Engine"
    (Author.schema
       ~description:
         "An engine: an inference provider and a model, which software does a \
          job or an actor's step with. An engine is not a principal: the \
          principal that used one names it on each write it produced with it \
          (`instrument`). A person who does a job uses none."
       ~type_:[ Object ]
       ~properties:
         [
           ("provider", Author.schema ~ref_:(Author.ref Inference_provider.v) ());
           ( "model",
             Author.schema
               ~description:
                 "The model identifier, as the provider names it: at most 256 \
                  code points."
               ~type_:[ String ] ~min_length:1 ~max_length:256 () );
         ]
       ~required:[ "provider"; "model" ]
       ~additional_properties:(Boolean_schema false) ())
