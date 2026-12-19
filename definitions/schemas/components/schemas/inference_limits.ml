open Xynolog_protocol_schema

let v =
  Author.component "InferenceLimits"
    (Author.schema
       ~description:
         "A model's ceilings as its engine has learned them: from the provider \
          itself where the provider states them (WORKER-SERVICE.md: Ollama's \
          /api/show, M2; Anthropic's Models API, M5; Google's models.get, M6; \
          the window of Together's model list, M8), and otherwise from the \
          model catalogue the service's document names (B4): all of an OpenAI \
          model's (M7), and what a Together model writes. Semantics differ by \
          provider shape: Anthropic and Google report maximum input tokens in \
          contextTokens with a separate output ceiling in maxOutputTokens; \
          Ollama reports the shared input+output window and mirrors it into \
          both fields (there is no separate output ceiling), so \
          maxOutputTokens === contextTokens signals a shared window."
       ~type_:[ Object ]
       ~properties:
         [
           ( "contextTokens",
             Author.schema
               ~description:
                 "The context window in tokens. Anthropic and Google: maximum \
                  input tokens (output has its own ceiling). Ollama, OpenAI \
                  and Together: the shared input+output window."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "maxOutputTokens",
             Author.schema
               ~description:
                 "Maximum output tokens per generation. Equal to contextTokens \
                  when the provider has a single shared window."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "acceptsTemperature",
             Author.schema
               ~description:
                 "Whether this engine accepts a caller-supplied sampling \
                  temperature (Anthropic: false, since under version \
                  2026-10-21 of its API, which every request of an Anthropic \
                  engine names, the provider refuses a temperature on every \
                  model, WORKER-SERVICE.md M5; Ollama: always true, M2; \
                  Google, OpenAI and Together: what the model catalogue says, \
                  M6 to M8). Consumers treat only an explicit false as 'hide \
                  temperature controls' — absence means no claim."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "contextTokens"; "maxOutputTokens" ]
       ())
