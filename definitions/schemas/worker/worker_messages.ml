open Xynolog_protocol_schema

let v =
  Author.table_schema "worker" "messages"
    (Author.schema
       ~description:
         "definitions/tables/worker/messages.ml: the words of a Worker \
          service's refusals to start, of the errors it fails a job with, of \
          the refusals of the factory that makes an engine's client, and of \
          the messages it logs that a reader relies on."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "boot",
             Author.schema
               ~description:
                 "Each refusal to start, written in \
                  definitions/tables/service_environment/boot_refusals.ml's \
                  `line`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"OwnBootRefusal" ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"The situation's name."
                                  ~type_:[ String ] ~min_length:1
                                  ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                              ( "situation",
                                Author.schema
                                  ~description:
                                    "When it is written, and what fills each \
                                     `{name}` of its text."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "refusal",
                                Author.schema
                                  ~description:
                                    "The refusal, in place of the line's \
                                     `{refusal}`. A `{name}` in it is filled \
                                     with what the row's `situation` names, \
                                     and nothing else in it varies."
                                  ~type_:[ String ] ~min_length:1 () );
                            ]
                          ~required:[ "name"; "situation"; "refusal" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"SharedBootRefusal"
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"The situation's name."
                                  ~type_:[ String ] ~min_length:1
                                  ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                              ( "situation",
                                Author.schema
                                  ~description:
                                    "When it is written. What fills its text \
                                     is the shared row's."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "bootRefusal",
                                Author.schema
                                  ~description:
                                    "The `name` of the row of \
                                     definitions/tables/service_environment/boot_refusals.ml's \
                                     `refusals` that is this refusal, with \
                                     `{service}` and `{schema}` the service's \
                                     and its document's, as its table's \
                                     `$comment` names them."
                                  ~type_:[ String ] ~min_length:1 () );
                            ]
                          ~required:[ "name"; "situation"; "bootRefusal" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
           ( "reasons",
             Author.schema
               ~description:"Each line of the `{reasons}` of `invalid`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "line",
                          Author.schema
                            ~description:
                              "The line, indented by two spaces. A `{name}` in \
                               it is filled with what the row's `situation` \
                               names, and nothing else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "line" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "job",
             Author.schema
               ~description:
                 "How an error names the job, by its type, as `{job}`: \
                  `{motivation}` is a mark job's motivation."
               ~type_:[ Object ]
               ~properties:
                 [
                   ("mark", Author.schema ~type_:[ String ] ~min_length:1 ());
                   ("yield", Author.schema ~type_:[ String ] ~min_length:1 ());
                 ]
               ~required:[ "mark"; "yield" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "errors",
             Author.schema
               ~description:
                 "Each error a job is failed with that is the worker's own: \
                  the `error` of its `job:fail`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "error",
                          Author.schema
                            ~description:
                              "The error. `{job}` in it is the job, as `job` \
                               names it. A `{name}` in it is filled with what \
                               the row's `situation` names, and nothing else \
                               in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "error" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "factory",
             Author.schema
               ~description:
                 "Each refusal of the factory that makes an engine's client, \
                  which a service's refusal to start carries as its \
                  `{refused}`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "refused",
                          Author.schema
                            ~description:
                              "The refusal. A `{name}` in it is filled with \
                               what the row's `situation` names, and nothing \
                               else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "refused" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "details",
             Author.schema ~description:"Each `{detail}` of `unreadable`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "detail",
                          Author.schema
                            ~description:
                              "The detail. A `{name}` in it is filled with \
                               what the row's `situation` names, and nothing \
                               else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "detail" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "waits",
             Author.schema ~description:"Each `{said}` of `wait-stated`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "said",
                          Author.schema
                            ~description:
                              "The wait, as the header stated it. A `{name}` \
                               in it is filled with what the row's `situation` \
                               names, and nothing else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "said" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "said",
             Author.schema
               ~description:
                 "Each `{said}` that is a refusal's own words: a provider's, \
                  in `anthropic-refused`, and a PDF's compile's, in \
                  `pdf-cut-off` and `pdf-uncompiled`, where the compiler had \
                  none."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "said",
                          Author.schema
                            ~description:
                              "What the refusal says. A `{name}` in it is \
                               filled with what the row's `situation` names, \
                               and nothing else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "said" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "stopDetails",
             Author.schema
               ~description:
                 "Each part of `withheld`'s `{why}`, in the order of its rows: \
                  a part is there where its `situation` holds, and `{why}` is \
                  empty where none does."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "said",
                          Author.schema
                            ~description:
                              "The part. A `{name}` in it is filled with what \
                               the row's `situation` names, and nothing else \
                               in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "said" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "logged",
             Author.schema
               ~description:
                 "Each message a Worker service logs that a reader of its \
                  output relies on, among them what its inference drivers and \
                  its limits answers log, which a Librarian logs too."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref_at Smelter_messages.v
                         "/properties/logged/items")
                    ())
               ~min_items:1 () );
         ]
       ~required:
         [
           "$comment";
           "boot";
           "reasons";
           "job";
           "errors";
           "factory";
           "details";
           "waits";
           "said";
           "stopDetails";
           "logged";
         ]
       ~additional_properties:(Boolean_schema false) ())
