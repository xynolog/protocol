open Xynolog_protocol_schema

let v =
  Author.component "InferenceProvider"
    (Author.schema
       ~description:
         "The inference provider: who serves the model. `anthropic`, `google`, \
          `openai` and `together` are those companies' own APIs. `llamacpp`, \
          `ollama` and `vllm` are servers a deployment runs or reaches, each \
          named for the server's software. Which of them take a key, and what \
          each is called, is definitions/tables/inference/provider_keys.ml's \
          to say."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "anthropic";
           String_literal "google";
           String_literal "llamacpp";
           String_literal "ollama";
           String_literal "openai";
           String_literal "together";
           String_literal "vllm";
         ]
       ())
