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
          model's (M7), and what a Together model writes and the most input it \
          takes. contextTokens is the most input a model takes, and \
          maxOutputTokens the most it writes. Ollama has one window for both \
          and no separate ceiling on either, so it reports the window as both: \
          maxOutputTokens === contextTokens is read as a shared window."
       ~type_:[ Object ]
       ~properties:
         [
           ( "contextTokens",
             Author.schema
               ~description:
                 "The most input the model takes, in tokens. Ollama: its \
                  window, which what it writes shares. OpenAI and Together: \
                  the window too, where nothing states that the model takes \
                  less input than that."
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
