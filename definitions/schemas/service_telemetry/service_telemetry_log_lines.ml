open Xynolog_protocol_schema

let v =
  Author.table_schema "service-telemetry" "log-lines"
    (Author.schema
       ~description:
         "definitions/tables/service_telemetry/log_lines.ml: the lines a \
          service writes to its log, and the line of its supervisor it counts."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "logger",
             Author.schema ~description:"The lines of a service's logger."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "services",
                     Author.schema
                       ~description:
                         "The services whose document names a LogFormat."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "archivist";
                                String_literal "dispatcher";
                                String_literal "gateway";
                              ]
                            ())
                       ~min_items:1 ~unique_items:true () );
                   ( "json",
                     Author.schema ~description:"A line of the `json` format."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "first",
                             Author.schema
                               ~description:"Its first members, in order."
                               ~type_:[ Array ]
                               ~items:
                                 (Author.schema ~description:"A member."
                                    ~type_:[ String ] ~min_length:1 ())
                               ~min_items:1 () );
                           ( "requestId",
                             Author.schema
                               ~description:
                                 "The member that names the request a line was \
                                  logged while answering."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "trace",
                             Author.schema
                               ~description:
                                 "The members that name the active trace and \
                                  span, in that order."
                               ~type_:[ Array ]
                               ~items:
                                 (Author.schema ~description:"A member."
                                    ~type_:[ String ] ~min_length:1 ())
                               ~min_items:2 ~max_items:2 () );
                           ( "last",
                             Author.schema
                               ~description:"Its last member: the moment."
                               ~type_:[ String ] ~min_length:1 () );
                         ]
                       ~required:[ "first"; "requestId"; "trace"; "last" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "simple",
                     Author.schema ~description:"A line of the `simple` format."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "services"; "json"; "simple" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "bus",
             Author.schema ~description:"A line of the bus log."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "line",
                     Author.schema ~description:"Its head." ~type_:[ String ]
                       ~min_length:1 () );
                   ( "parts",
                     Author.schema
                       ~description:
                         "What follows the head, in order, each where there is \
                          one."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "part",
                                  Author.schema ~description:"What it shows."
                                    ~type_:[ String ] ~min_length:1 () );
                                ( "text",
                                  Author.schema ~description:"Its text."
                                    ~type_:[ String ] ~min_length:1 () );
                                ( "characters",
                                  Author.schema
                                    ~description:
                                      "How many characters of it are shown, \
                                       from its first."
                                    ~type_:[ Integer ] ~minimum:1.
                                    ~maximum:9007199254740991. () );
                              ]
                            ~required:[ "part"; "text" ]
                            ~additional_properties:(Boolean_schema false) ())
                       ~min_items:1 () );
                   ( "ops",
                     Author.schema ~description:"Each operation a line names."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "EMIT";
                                String_literal "RECV";
                                String_literal "SSE";
                                String_literal "PUT";
                                String_literal "GET";
                                String_literal "LINGER";
                              ]
                            ())
                       ~min_items:1 ~unique_items:true () );
                   ( "lingerNote",
                     Author.schema
                       ~description:"What a LINGER line says after its channel."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "line"; "parts"; "ops"; "lingerNote" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "supervisor",
             Author.schema
               ~description:
                 "The line the supervisor writes when it starts a service."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "line",
                     Author.schema ~description:"The line." ~type_:[ String ]
                       ~min_length:1 () );
                   ( "counted",
                     Author.schema
                       ~description:
                         "What a service counts the lines that hold of, for \
                          each of its lives."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "line"; "counted" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "$comment"; "logger"; "bus"; "supervisor" ]
       ~additional_properties:(Boolean_schema false) ())
