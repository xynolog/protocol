open Xynolog_protocol_schema

let v =
  Author.component "GenerationJobRequest"
    (Author.schema
       ~description:
         "What a `yield` job that yields a resource is asked to make: every \
          parameter of GenerationJobParams but its `context`, the input the \
          resource is made from. It is what `job:queued` carries of the job's \
          parameters."
       ~type_:[ Object ]
       ~properties:
         [
           ( "yields",
             Author.schema
               ~description:
                 "What the job yields: a resource. A job that yields a \
                  resource's anchored text takes other parameters."
               ~type_:[ String ]
               ~enum:[ String_literal Job_yield.resource ]
               () );
           ( "title",
             Author.schema
               ~description:
                 "Title of the generated resource. Not empty: the gateway \
                  refuses a `job:create` whose title is."
               ~type_:[ String ] ~min_length:1 () );
           ( "storageUri",
             Author.schema
               ~description:
                 "Storage URI for the generated resource's content — \
                  AUTHORITATIVE: the worker writes exactly here and never \
                  derives a location from the title. Not empty, and there is \
                  no fallback: the gateway refuses a `job:create` whose \
                  storageUri is. No part of its path begins with a `.`, unless \
                  it is `.` alone. No other file is there, and no resource \
                  holds one there, by whatever name of the place, though the \
                  file be gone. The Archivist refuses the content otherwise, \
                  once it is made."
               ~type_:[ String ] ~min_length:1 () );
           ( "prompt",
             Author.schema
               ~description:
                 "Refining instruction, composed with `task` (task = what, \
                  prompt = how)."
               ~type_:[ String ] () );
           ( "entityTypes",
             Author.schema
               ~description:
                 "Entity-type tags to stamp on the synthesized resource. Used \
                  both as a prompt bias for the generation worker and as the \
                  `entityTypes` set on the resulting resource."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "language",
             Author.schema
               ~description:
                 "Annotation/resource body locale — language the generated \
                  resource is written in (typically the user's UI locale). \
                  BCP-47."
               ~type_:[ String ] () );
           ( "sourceLanguage",
             Author.schema
               ~description:
                 "Source-resource locale — language of the resource being \
                  referenced, used in the prompt so the LLM understands \
                  embedded source-context snippets when source ≠ target \
                  language. BCP-47."
               ~type_:[ String ] () );
           ( "temperature",
             Author.schema
               ~description:
                 "Sampling temperature for the generation, sent where the \
                  engine's provider takes one (WORKER-SERVICE.md Y2). An \
                  Anthropic engine sends none, whatever the job says (D20)."
               ~type_:[ Number ] () );
           ( "maxTokens",
             Author.schema
               ~description:
                 "Output token budget forwarded to the model. Length never \
                  determines structure."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "outputMediaType",
             Author.schema
               ~ref_:(Author.ref Supported_media_type.v)
               ~description:
                 "Requested media type of the generated resource's content. \
                  Default `text/markdown` at the worker, which validates it \
                  against its supported output set and FAILS the job for \
                  anything it can't write — not a silent fallback."
               () );
           ( "task",
             Author.schema
               ~description:
                 "What the model is asked to produce — the prompt's framing \
                  verb. The examples are the values the worker has tested \
                  framings for, the `tasks` of \
                  definitions/tables/worker/generation_choices.ml; any other \
                  string is used VERBATIM as the framing instruction (loud \
                  degrade: the worker warns, never silently falls back). Unset \
                  ⇒ 'resource'."
               ~type_:[ String ]
               ~examples:
                 [ `String "resource"; `String "answer"; `String "summary" ]
               () );
           ( "structure",
             Author.schema
               ~description:
                 "How the output is internally segmented — shape for \
                  text-bearing media, subordinate to `outputMediaType` (never \
                  its peer). The examples are the values the worker has \
                  directives of its own for, the `structures` of \
                  definitions/tables/worker/generation_choices.ml; any other \
                  string becomes a freeform \"organize as: …\" directive (loud \
                  degrade). Unset ⇒ NO structure directive at all — the task \
                  framing and the model determine shape."
               ~type_:[ String ]
               ~examples:[ `String "prose"; `String "sections"; `String "chat" ]
               () );
           ( "cite",
             Author.schema
               ~description:
                 "Ask the model to cite its sources, by the ids the gathered \
                  context labels its passages with. The model wraps the words \
                  a source supports as `[[<id>: <claim>]]`, the ids of several \
                  sources separated by commas; a bare `[[<id>]]` is replaced \
                  by the source's name. The worker checks every id against the \
                  gathered context (an id it did not show is dropped, with a \
                  warning), takes every token out of the stored content, and \
                  mints a W3C linking annotation on the new resource over \
                  exactly the words each token cites."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "yields"; "title"; "storageUri" ]
       ())
