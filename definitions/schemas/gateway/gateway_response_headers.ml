open Xynolog_protocol_schema

let v =
  Author.table_schema "gateway" "response-headers"
    (Author.schema
       ~description:
         "definitions/tables/gateway/response_headers.ml: the headers on every \
          response the gateway sends."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "every",
             Author.schema
               ~description:"Each header every response carries, and its value."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema
                            ~description:
                              "A header's name, as HTTP spells it; a receiver \
                               reads it in any case."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[A-Za-z][A-Za-z0-9-]*$" () );
                        ( "value",
                          Author.schema ~description:"Its value, exactly."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "value" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "requestId",
             Author.schema ~description:"The header that names the request."
               ~type_:[ String ] ~min_length:1
               ~pattern:"^[A-Za-z][A-Za-z0-9-]*$" () );
           ( "absent",
             Author.schema ~description:"Each header no response carries."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:
                      "A header's name, as HTTP spells it; a receiver reads it \
                       in any case."
                    ~type_:[ String ] ~min_length:1
                    ~pattern:"^[A-Za-z][A-Za-z0-9-]*$" ())
               ~min_items:1 () );
           ( "preflight",
             Author.schema
               ~description:"How the gateway answers an `OPTIONS` request."
               ~type_:[ Object ]
               ~properties:
                 [
                   ("status", Author.schema ~ref_:(Author.ref Http_status.v) ());
                   ( "headers",
                     Author.schema
                       ~description:
                         "Each header it carries beside those of `every`, and \
                          its value."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "name",
                                  Author.schema
                                    ~description:
                                      "A header's name, as HTTP spells it; a \
                                       receiver reads it in any case."
                                    ~type_:[ String ] ~min_length:1
                                    ~pattern:"^[A-Za-z][A-Za-z0-9-]*$" () );
                                ( "value",
                                  Author.schema
                                    ~description:"Its value, exactly."
                                    ~type_:[ String ] ~min_length:1 () );
                              ]
                            ~required:[ "name"; "value" ]
                            ~additional_properties:(Boolean_schema false) ())
                       ~min_items:1 () );
                   ( "echoes",
                     Author.schema
                       ~description:
                         "Each header it carries when the request carries the \
                          header it echoes, with that header's value."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "name",
                                  Author.schema
                                    ~description:
                                      "A header's name, as HTTP spells it; a \
                                       receiver reads it in any case."
                                    ~type_:[ String ] ~min_length:1
                                    ~pattern:"^[A-Za-z][A-Za-z0-9-]*$" () );
                                ( "of",
                                  Author.schema
                                    ~description:
                                      "The request's header whose value it \
                                       carries."
                                    ~type_:[ String ] ~min_length:1
                                    ~pattern:"^[A-Za-z][A-Za-z0-9-]*$" () );
                              ]
                            ~required:[ "name"; "of" ]
                            ~additional_properties:(Boolean_schema false) ())
                       ~min_items:1 () );
                   ( "vary",
                     Author.schema
                       ~description:
                         "The value of the `Vary` it carries when it echoes a \
                          header: the request headers it echoes."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "status"; "headers"; "echoes"; "vary" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "$comment"; "every"; "requestId"; "absent"; "preflight" ]
       ~additional_properties:(Boolean_schema false) ())
