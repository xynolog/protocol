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
         Ollama takes none. `called` is what a service's words call a \
         provider, `key-required`'s `{called}` among them.";
      providers =
        [
          (Anthropic, { key = Always; called = "Anthropic" });
          (Google, { key = Always; called = "Google" });
          (Llamacpp, { key = Where_set; called = "llama.cpp" });
          (Ollama, { key = Never; called = "Ollama" });
          (Openai, { key = Always; called = "OpenAI" });
          (Together, { key = Always; called = "Together" });
          (Vllm, { key = Where_set; called = "vLLM" });
        ];
    }
