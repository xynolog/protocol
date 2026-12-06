open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "Provider"
    (Author.schema ~title:"Provider"
       ~description:"How an inference provider is reached." ~type_:[ Object ]
       ~properties:
         [
           ( "baseURL",
             Author.schema
               ~description:
                 "Where the provider's API is reached. Anthropic's own API, \
                  and the shared Ollama, are stated by no baseURL."
               ~type_:[ String ] ~min_length:1 () );
           ("apiKey", Author.schema ~ref_:(Author.ref Secret_ref.v) ());
         ]
       ~additional_properties:(Boolean_schema false) ())
