open Xynolog_protocol_schema

let v =
  Author.table_schema "gateway" "messages"
    (Author.schema
       ~description:
         "definitions/tables/gateway/messages.ml: the words of the gateway's \
          own refusals."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "messages",
             Author.schema ~description:"Each refusal the gateway makes itself."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "status",
                          Author.schema ~ref_:(Author.ref Http_status.v) () );
                        ( "code",
                          Author.schema
                            ~description:
                              "Its `code`, where it carries one: a \
                               LimitRefusal's, or the transport code \
                               definitions/tables/errors/codes.ml names for \
                               its status."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When the gateway answers it, and what fills \
                               each `{name}` of its texts."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "error",
                          Author.schema
                            ~description:
                              "Its text. A `{name}` in it is filled with what \
                               the row's `situation` names, and nothing else \
                               in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "hint",
                          Author.schema
                            ~description:"Its `hint`, where it carries one."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "status"; "situation"; "error" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "failures",
             Author.schema
               ~description:
                 "Each failure frame the gateway delivers itself, on the \
                  stream of the client whose request it answers."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "code",
                          Author.schema ~description:"Its `code`."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When the gateway answers it, and what fills \
                               each `{name}` of its texts."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "message",
                          Author.schema
                            ~description:
                              "Its text. A `{name}` in it is filled with what \
                               the row's `situation` names, and nothing else \
                               in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "code"; "situation"; "message" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "challenges",
             Author.schema ~description:"The `WWW-Authenticate` of a 401."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "noCredential",
                     Author.schema
                       ~description:
                         "For a request that presents no credential. The \
                          challenge. `{origin}` is the origin the Unauthorized \
                          response names: `http://` and the request's `Host`, \
                          or, for a request that names none, the gateway's \
                          `publicUrl`."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "refused",
                     Author.schema
                       ~description:
                         "For a request whose credential, a bearer token or a \
                          media token, is refused. The challenge. `{origin}` \
                          is the origin the Unauthorized response names: \
                          `http://` and the request's `Host`, or, for a \
                          request that names none, the gateway's `publicUrl`."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "noCredential"; "refused" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "$comment"; "messages"; "failures"; "challenges" ]
       ~additional_properties:(Boolean_schema false) ())
