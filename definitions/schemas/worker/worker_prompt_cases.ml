open Xynolog_protocol_schema

let v =
  Author.table_schema "worker" "prompt-cases"
    (Author.schema
       ~description:
         "definitions/tables/worker/prompt_cases.ml: each prompt a Worker \
          service sends a model, what job asks it and what it carries, and \
          each request it is sent in."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"MarkPrompt"
                          ~description:"A prompt a mark job asks."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "name",
                                Author.schema
                                  ~description:
                                    "The prompt's name, unique in the table."
                                  ~type_:[ String ]
                                  ~pattern:"^[a-z0-9]+(-[a-z0-9]+)*$" () );
                              ( "job",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "mark" ] () );
                              ( "params",
                                Author.schema
                                  ~ref_:(Author.ref Mark_job_params.v)
                                  ~description:"What the job was created with."
                                  () );
                              ( "schema",
                                Author.schema ~ref_:(Author.ref Tag_schema.v)
                                  ~description:
                                    "The tag schema the Dispatcher hands a \
                                     tagging job beside its params. On a \
                                     tagging job, and on no other."
                                  () );
                              ( "asks",
                                Author.schema
                                  ~description:
                                    "The row of \
                                     definitions/tables/worker/answer_formats.ml \
                                     the answer is asked for in."
                                  ~type_:[ String ] ~pattern:"^[a-z]+$" () );
                              ( "about",
                                Author.schema
                                  ~description:
                                    "The one entity type a linking prompt asks \
                                     of, or the one category a tagging prompt \
                                     does."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "piece",
                                Author.schema
                                  ~description:"The text the prompt carries."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "prompt",
                                Author.schema
                                  ~description:
                                    "The prompt, lines parted by a line feed, \
                                     with no line feed at its end."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "requests",
                                Author.schema
                                  ~description:
                                    "Each request the prompt is sent in, by \
                                     the engine it is sent to."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~one_of:
                                         [
                                           Author.schema ~title:"OllamaRequest"
                                             ~type_:[ Object ]
                                             ~properties:
                                               [
                                                 ( "provider",
                                                   Author.schema
                                                     ~type_:[ String ]
                                                     ~enum:
                                                       [
                                                         String_literal "ollama";
                                                       ]
                                                     () );
                                                 ( "contextLength",
                                                   Author.schema
                                                     ~description:
                                                       "The context length \
                                                        `/api/show` reports \
                                                        for the model."
                                                     ~type_:[ Integer ]
                                                     ~minimum:1.
                                                     ~maximum:9007199254740991.
                                                     () );
                                                 ( "options",
                                                   Author.schema
                                                     ~description:
                                                       "The `options` of the \
                                                        generation, exactly."
                                                     ~type_:[ Object ]
                                                     ~properties:
                                                       [
                                                         ( "num_predict",
                                                           Author.schema
                                                             ~type_:[ Integer ]
                                                             ~minimum:1.
                                                             ~maximum:
                                                               9007199254740991.
                                                             () );
                                                         ( "num_ctx",
                                                           Author.schema
                                                             ~type_:[ Integer ]
                                                             ~minimum:1.
                                                             ~maximum:
                                                               9007199254740991.
                                                             () );
                                                         ( "temperature",
                                                           Author.schema
                                                             ~type_:[ Number ]
                                                             ~minimum:0. () );
                                                       ]
                                                     ~required:
                                                       [
                                                         "num_predict";
                                                         "num_ctx";
                                                         "temperature";
                                                       ]
                                                     ~additional_properties:
                                                       (Boolean_schema false) ()
                                                 );
                                               ]
                                             ~required:
                                               [
                                                 "provider";
                                                 "contextLength";
                                                 "options";
                                               ]
                                             ~additional_properties:
                                               (Boolean_schema false) ();
                                           Author.schema
                                             ~title:"AnthropicRequest"
                                             ~type_:[ Object ]
                                             ~properties:
                                               [
                                                 ( "provider",
                                                   Author.schema
                                                     ~type_:[ String ]
                                                     ~enum:
                                                       [
                                                         String_literal
                                                           "anthropic";
                                                       ]
                                                     () );
                                                 ( "maxInputTokens",
                                                   Author.schema
                                                     ~description:
                                                       "The `max_input_tokens` \
                                                        the Models API reports \
                                                        for the model."
                                                     ~type_:[ Integer ]
                                                     ~minimum:1.
                                                     ~maximum:9007199254740991.
                                                     () );
                                                 ( "maxOutputTokens",
                                                   Author.schema
                                                     ~description:
                                                       "The `max_tokens` the \
                                                        Models API reports for \
                                                        the model."
                                                     ~type_:[ Integer ]
                                                     ~minimum:1.
                                                     ~maximum:9007199254740991.
                                                     () );
                                                 ( "maxTokens",
                                                   Author.schema
                                                     ~description:
                                                       "The request's \
                                                        `max_tokens`."
                                                     ~type_:[ Integer ]
                                                     ~minimum:1.
                                                     ~maximum:9007199254740991.
                                                     () );
                                                 ( "stream",
                                                   Author.schema
                                                     ~description:
                                                       "Whether the request \
                                                        asks for a stream."
                                                     ~type_:[ Boolean ] () );
                                               ]
                                             ~required:
                                               [
                                                 "provider";
                                                 "maxInputTokens";
                                                 "maxOutputTokens";
                                                 "maxTokens";
                                                 "stream";
                                               ]
                                             ~additional_properties:
                                               (Boolean_schema false) ();
                                         ]
                                       ())
                                  ~min_items:1 () );
                            ]
                          ~required:
                            [
                              "why";
                              "name";
                              "job";
                              "params";
                              "asks";
                              "piece";
                              "prompt";
                              "requests";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"YieldPrompt"
                          ~description:"The prompt a yield job asks."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "name",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/name")
                                  () );
                              ( "job",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "yield" ] () );
                              ( "params",
                                Author.schema
                                  ~ref_:(Author.ref Generation_job_params.v)
                                  ~description:"What the job was created with."
                                  () );
                              ( "repair",
                                Author.schema
                                  ~description:
                                    "What the prompt hands back, when it asks \
                                     again for a PDF whose source did not \
                                     compile (WORKER-SERVICE.md Y12)."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "error",
                                        Author.schema
                                          ~description:
                                            "What the compiler said of the \
                                             source."
                                          ~type_:[ String ] ~min_length:1 () );
                                      ( "source",
                                        Author.schema
                                          ~description:
                                            "The source that did not compile, \
                                             its citation marks taken out."
                                          ~type_:[ String ] ~min_length:1 () );
                                    ]
                                  ~required:[ "error"; "source" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "piece",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/piece")
                                  () );
                              ( "prompt",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/prompt")
                                  () );
                              ( "requests",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/requests")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "name";
                              "job";
                              "params";
                              "piece";
                              "prompt";
                              "requests";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
