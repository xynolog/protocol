open Xynolog_protocol_schema

let v =
  Author.table_schema "archivist" "messages"
    (Author.schema
       ~description:
         "definitions/tables/archivist/messages.ml: the words of the \
          Archivist's own refusals, and of the messages it logs that a reader \
          relies on."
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
                 "Each refusal to start of the Archivist's own, written in \
                  definitions/tables/service_environment/boot_refusals.ml's \
                  `line`."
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
                        ( "refusal",
                          Author.schema
                            ~description:
                              "The refusal, in place of the line's \
                               `{refusal}`. A `{name}` in it is filled with \
                               what the row's `situation` names, and nothing \
                               else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "refusal" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "unsent",
             Author.schema
               ~description:
                 "The failure a reply that cannot be sent is answered with \
                  instead, on the operation's failure channel."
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
                        ( "message",
                          Author.schema
                            ~description:
                              "The failure's `message`. A `{name}` in it is \
                               filled with what the row's `situation` names, \
                               and nothing else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "message" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "refusals",
             Author.schema
               ~description:
                 "Each refusal of an operation, on the operation's failure \
                  channel."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "operations",
                          Author.schema
                            ~description:
                              "The operations it refuses: requests of \
                               definitions/tables/bus/registry.ml's operations \
                               that the Archivist answers. `{channel}` in the \
                               message is the one refused."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ]
                                 ~pattern:"^[a-z]+:[a-z][a-z-]*[a-z]$" ())
                            ~min_items:1 ~unique_items:true () );
                        ( "code",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Command_error.v "/properties/code")
                            () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "message",
                          Author.schema
                            ~description:
                              "The failure's `message`. A `{name}` in it is \
                               filled with what the row's `situation` names, \
                               and nothing else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "operations"; "situation"; "message" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "unauthorized",
             Author.schema
               ~description:
                 "The refusal of every route of the HTTP surface but \
                  `/health`: a token that is missing, or not of the knowledge \
                  base's issuer and audience, or without the service role."
               ~type_:[ Object ]
               ~properties:
                 [
                   ("status", Author.schema ~ref_:(Author.ref Http_status.v) ());
                   ( "error",
                     Author.schema ~description:"The body's `error`."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "presented",
                     Author.schema
                       ~description:
                         "The `WWW-Authenticate` header when a token was \
                          presented."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "absent",
                     Author.schema
                       ~description:
                         "The `WWW-Authenticate` header when none was."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "status"; "error"; "presented"; "absent" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "http",
             Author.schema
               ~description:
                 "Each other error a route of the HTTP surface answers with."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "method",
                          Author.schema ~description:"The route's method."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "GET";
                                String_literal "PUT";
                                String_literal "POST";
                              ]
                            () );
                        ( "route",
                          Author.schema
                            ~description:
                              "The route, as the Archivist's API names its \
                               path."
                            ~type_:[ String ] ~pattern:"^/" () );
                        ( "status",
                          Author.schema ~ref_:(Author.ref Http_status.v) () );
                        ( "code",
                          Author.schema
                            ~description:
                              "The body's `code`, where it carries one."
                            ~type_:[ String ] ~pattern:"^[a-z][a-z-]*[a-z]$" ()
                        );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "error",
                          Author.schema
                            ~description:
                              "The body's `error`. A `{name}` in it is filled \
                               with what the row's `situation` names, and \
                               nothing else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:
                      [
                        "name";
                        "method";
                        "route";
                        "status";
                        "situation";
                        "error";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "logged",
             Author.schema
               ~description:
                 "Each message the Archivist logs that a reader of its output \
                  relies on."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "level",
                          Author.schema ~ref_:(Author.ref Log_level.v) () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "message",
                          Author.schema
                            ~description:"The line's message, word for word."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "fields",
                          Author.schema
                            ~description:
                              "The fields the line is logged with whose form \
                               is stated, by name: each a text whose `{name}` \
                               is filled as the row's `situation` says. The \
                               line may carry others."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema
                                 ~description:
                                   "The field's value. A `{name}` in it is \
                                    filled with what the row's `situation` \
                                    names, and nothing else in it varies."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                      ]
                    ~required:
                      [ "name"; "level"; "situation"; "message"; "fields" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:
         [
           "$comment";
           "boot";
           "unsent";
           "refusals";
           "unauthorized";
           "http";
           "logged";
         ]
       ~additional_properties:(Boolean_schema false) ())
