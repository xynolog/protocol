open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "get-conversation-run"
    {
      get =
        Some
          {
            operation_id = "getConversationRun";
            summary = "Get a run of a conversation";
            description =
              "A run of a model over a conversation: what it was given and \
               shown, how it stands, and each tool it called, with what became \
               of the call and what the model was told, with people named. It \
               is the Archivist's answer, passed through as it arrives. What a \
               tool answers may be longer than a bus message, so this read is \
               here and not on the bus.";
            tags = Some [ "Conversations" ];
            security = [ [ ("bearerAuth", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "conversationId";
                      in_ = Path;
                      required = true;
                      description = None;
                      schema =
                        Author.schema
                          ~ref_:
                            (Author.ref Definitions_schemas.Conversation_id.v)
                          ();
                    };
                  Inline
                    {
                      name = "runId";
                      in_ = Path;
                      required = true;
                      description = None;
                      schema =
                        Author.schema
                          ~ref_:(Author.ref Definitions_schemas.Run_id.v)
                          ();
                    };
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The run";
                      headers =
                        Some
                          [
                            ( "Cache-Control",
                              {
                                description =
                                  "A run grows until it ends, so a cache must \
                                   revalidate.";
                                required = true;
                                schema =
                                  Author.schema ~type_:[ String ]
                                    ~enum:[ String_literal "no-cache" ]
                                    ();
                              } );
                          ];
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas
                                         .Conversation_run_detail
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "The knowledge base has no such conversation, or it \
                         has no such run; or an id of the path is not what its \
                         kind of id is, and so names nothing.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
                ("429", Ref (Author.file_ref Too_many_requests.v));
                ("503", Ref (Author.file_ref Service_unavailable.v));
                ("500", Ref (Author.file_ref Internal_error.v));
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
