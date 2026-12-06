open Xynolog_protocol_schema

let v =
  Author.component "InferenceLimits"
    (Author.schema
       ~description:
         "A provider's actual ceilings for a model, discovered from the \
          provider itself (Anthropic Models API; Ollama /api/show) — never \
          hand-maintained constants. Semantics differ by provider shape: \
          Anthropic reports maximum input tokens in contextTokens with a \
          separate output ceiling in maxOutputTokens; Ollama reports the \
          shared input+output window and mirrors it into both fields (there is \
          no separate output ceiling), so maxOutputTokens === contextTokens \
          signals a shared window."
       ~type_:[ Object ]
       ~properties:
         [
           ( "contextTokens",
             Author.schema
               ~description:
                 "The context window in tokens. Anthropic: maximum input \
                  tokens (output has its own ceiling). Ollama: the shared \
                  input+output window."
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
                  temperature, measured against the provider (Anthropic: an \
                  active probe at discovery, because some models reject the \
                  parameter outright and the Models API does not say; Ollama: \
                  always true). Consumers treat only an explicit false as \
                  'hide temperature controls' — absence means no claim."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "contextTokens"; "maxOutputTokens" ]
       ())
