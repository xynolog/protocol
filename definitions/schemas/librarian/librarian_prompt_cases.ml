open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "prompt-cases"
    (Author.schema
       ~description:
         "definitions/tables/librarian/prompt_cases.ml: the five prompts the \
          Librarian sends a model: what each is made from, its text, and what \
          it is sent with."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "elements",
             Author.schema
               ~description:
                 "The schema of each element asked for, by the name of the \
                  prompt that asks for elements."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "score",
                     Author.schema ~ref_:(Author.ref Json_schema.v)
                       ~comment:
                         "The JSON Schema a provider holds each element of the \
                          reply to a score prompt to."
                       () );
                   ( "reference-suggestions",
                     Author.schema ~ref_:(Author.ref Json_schema.v)
                       ~comment:
                         "The JSON Schema a provider holds each element of the \
                          reply to a reference-suggestions prompt to."
                       () );
                 ]
               ~required:[ "score"; "reference-suggestions" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "prompt",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "score" ] () );
                              ( "from",
                                Author.schema
                                  ~description:
                                    "What a score prompt is made from: one or \
                                     both of `selected` and `hint`."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "selected",
                                        Author.schema
                                          ~description:
                                            "The text the annotation selects."
                                          ~type_:[ String ] () );
                                      ( "hint",
                                        Author.schema
                                          ~description:
                                            "What the annotation's author \
                                             typed to say what is meant."
                                          ~type_:[ String ] () );
                                      ( "motivation",
                                        Author.schema
                                          ~ref_:(Author.ref Motivation.v) () );
                                      ( "source",
                                        Author.schema
                                          ~description:
                                            "The name of the resource the \
                                             annotation is on."
                                          ~type_:[ String ] () );
                                      ( "body",
                                        Author.schema
                                          ~description:
                                            "The text of the annotation's body."
                                          ~type_:[ String ] () );
                                      ( "entityTypes",
                                        Author.schema
                                          ~description:
                                            "The annotation's entity types."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                      ( "connected",
                                        Author.schema
                                          ~description:
                                            "The names of the resources the \
                                             annotation's resource is \
                                             connected to, in the gathered \
                                             graph's order."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                      ( "relationship",
                                        Author.schema
                                          ~description:
                                            "The relationship sentence \
                                             gathered for the annotation."
                                          ~type_:[ String ] () );
                                      ( "candidates",
                                        Author.schema
                                          ~description:
                                            "The candidates, in an order no \
                                             rule of ranking changes."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "id",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_id.v) () );
                                                   ( "name",
                                                     Author.schema
                                                       ~description:
                                                         "The candidate's name."
                                                       ~type_:[ String ] () );
                                                   ( "entityTypes",
                                                     Author.schema
                                                       ~description:
                                                         "The candidate's \
                                                          entity types."
                                                       ~type_:[ Array ]
                                                       ~items:
                                                         (Author.schema
                                                            ~type_:[ String ] ())
                                                       () );
                                                 ]
                                               ~required:
                                                 [ "id"; "name"; "entityTypes" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:
                                    [
                                      "motivation";
                                      "source";
                                      "entityTypes";
                                      "connected";
                                      "candidates";
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "text",
                                Author.schema
                                  ~description:
                                    "A text: a string, or a list of pieces \
                                     where it is long enough to be hard to \
                                     count."
                                  ~one_of:
                                    [
                                      Author.schema
                                        ~description:"The text whole."
                                        ~type_:[ String ] ();
                                      Author.schema
                                        ~description:
                                          "The text in pieces, one after \
                                           another."
                                        ~type_:[ Array ]
                                        ~items:
                                          (Author.schema
                                             ~one_of:
                                               [
                                                 Author.schema
                                                   ~description:
                                                     "A piece written as it is."
                                                   ~type_:[ String ] ();
                                                 Author.schema
                                                   ~description:
                                                     "A piece that is a text \
                                                      written many times."
                                                   ~type_:[ Object ]
                                                   ~properties:
                                                     [
                                                       ( "repeat",
                                                         Author.schema
                                                           ~description:
                                                             "What is written."
                                                           ~type_:[ String ]
                                                           ~min_length:1 () );
                                                       ( "times",
                                                         Author.schema
                                                           ~description:
                                                             "How many times \
                                                              it is written."
                                                           ~type_:[ Integer ]
                                                           ~minimum:1.
                                                           ~maximum:
                                                             9007199254740991.
                                                           () );
                                                     ]
                                                   ~required:
                                                     [ "repeat"; "times" ]
                                                   ~additional_properties:
                                                     (Boolean_schema false) ();
                                               ]
                                             ())
                                        ~min_items:1 ();
                                    ]
                                  () );
                              ( "maxTokens",
                                Author.schema
                                  ~description:
                                    "The token limit the prompt is sent with."
                                  ~type_:[ Integer ] ~minimum:1.
                                  ~maximum:9007199254740991. () );
                              ( "temperature",
                                Author.schema
                                  ~description:
                                    "The temperature the prompt is sent with."
                                  ~type_:[ Number ] ~minimum:0. () );
                            ]
                          ~required:
                            [
                              "why";
                              "prompt";
                              "from";
                              "text";
                              "maxTokens";
                              "temperature";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "prompt",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "relationship" ]
                                  () );
                              ( "from",
                                Author.schema
                                  ~description:
                                    "What a relationship prompt is made from."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "passage",
                                        Author.schema
                                          ~description:
                                            "The text the annotation selects."
                                          ~type_:[ String ] () );
                                      ( "connected",
                                        Author.schema
                                          ~description:
                                            "The names of the resources the \
                                             annotation's resource is \
                                             connected to."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                      ( "citedBy",
                                        Author.schema
                                          ~description:
                                            "The names of the resources that \
                                             cite the annotation's resource, \
                                             each once."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                      ( "siblingEntityTypes",
                                        Author.schema
                                          ~description:
                                            "The entity types of the other \
                                             annotations on the annotation's \
                                             resource, each once."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                      ( "entityTypes",
                                        Author.schema
                                          ~description:
                                            "The annotation's own entity types."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                    ]
                                  ~required:
                                    [
                                      "passage";
                                      "connected";
                                      "citedBy";
                                      "siblingEntityTypes";
                                      "entityTypes";
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "text",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/text")
                                  () );
                              ( "maxTokens",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/maxTokens")
                                  () );
                              ( "temperature",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/temperature")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "prompt";
                              "from";
                              "text";
                              "maxTokens";
                              "temperature";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "prompt",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "resource-summary" ]
                                  () );
                              ( "from",
                                Author.schema
                                  ~description:
                                    "What a resource-summary prompt is made \
                                     from."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "name",
                                        Author.schema
                                          ~description:"The resource's name."
                                          ~type_:[ String ] () );
                                      ( "content",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/text")
                                          () );
                                      ( "entityTypes",
                                        Author.schema
                                          ~description:
                                            "The resource's entity types."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                    ]
                                  ~required:[ "name"; "content"; "entityTypes" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "text",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/text")
                                  () );
                              ( "maxTokens",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/maxTokens")
                                  () );
                              ( "temperature",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/temperature")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "prompt";
                              "from";
                              "text";
                              "maxTokens";
                              "temperature";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "prompt",
                                Author.schema ~type_:[ String ]
                                  ~enum:
                                    [ String_literal "reference-suggestions" ]
                                  () );
                              ( "from",
                                Author.schema
                                  ~description:
                                    "What a reference-suggestions prompt is \
                                     made from."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "title",
                                        Author.schema
                                          ~description:"The reference's title."
                                          ~type_:[ String ] () );
                                      ( "entityType",
                                        Author.schema
                                          ~description:
                                            "One entity type of the reference."
                                          ~type_:[ String ] () );
                                      ( "stub",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/text")
                                          () );
                                    ]
                                  ~required:[ "title" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "text",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/text")
                                  () );
                              ( "maxTokens",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/maxTokens")
                                  () );
                              ( "temperature",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/temperature")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "prompt";
                              "from";
                              "text";
                              "maxTokens";
                              "temperature";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "prompt",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "annotation-summary" ]
                                  () );
                              ( "from",
                                Author.schema
                                  ~description:
                                    "What an annotation-summary prompt is made \
                                     from."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "resource",
                                        Author.schema
                                          ~description:"The resource's name."
                                          ~type_:[ String ] () );
                                      ( "before",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/text")
                                          () );
                                      ( "selected",
                                        Author.schema
                                          ~description:"The passage."
                                          ~type_:[ String ] () );
                                      ( "after",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/text")
                                          () );
                                      ( "entityTypes",
                                        Author.schema
                                          ~description:
                                            "The annotation's entity types."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                    ]
                                  ~required:
                                    [
                                      "resource";
                                      "before";
                                      "selected";
                                      "after";
                                      "entityTypes";
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "text",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/text")
                                  () );
                              ( "maxTokens",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/maxTokens")
                                  () );
                              ( "temperature",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/temperature")
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "prompt";
                              "from";
                              "text";
                              "maxTokens";
                              "temperature";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "elements"; "cases" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
