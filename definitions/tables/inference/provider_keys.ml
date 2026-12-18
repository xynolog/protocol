open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Inference_provider_keys

let v =
  Author.table "inference" "provider-keys" ~stamp
    {
      comment =
        "Which inference providers take a key (WORKER-SERVICE.md B4, \
         LIBRARIAN.md § Settings), as each factory that makes an engine's \
         client decides it: a key is the value of the variable an engine's \
         `apiKeyEnv` names. A client of a provider that `always` takes one is \
         refused where none is given (definitions/tables/worker/messages.ml's \
         `key-required`). The companies' APIs always take one. A llama.cpp \
         server and a vLLM server take one where whoever runs it set one. An \
         Ollama takes none.";
      providers =
        [
          ("anthropic", Always);
          ("google", Always);
          ("llamacpp", Where_set);
          ("ollama", Never);
          ("openai", Always);
          ("together", Always);
          ("vllm", Where_set);
        ];
    }
