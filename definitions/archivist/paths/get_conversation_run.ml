open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "get-conversation-run"
    {
      get =
        Some
          {
            operation_id = "getConversationRun";
            summary = "A run of a conversation";
            description =
              "A run of a model over a conversation, with its tool calls and \
               their results, as the conversation's log adds them up, with the \
               people it mentions named: what the gateway serves at its own \
               `GET /conversations/{conversationId}/runs/{runId}`.";
            tags = None;
            security = [ [ ("serviceAccount", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "conversationId";
                      in_ = Path;
                      required = true;
                      description = Some "The conversation.";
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
                      description = Some "The run.";
                      schema =
                        Author.schema
                          ~ref_:(Author.ref Definitions_schemas.Run_id.v)
                          ();
                    };
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The run.";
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
                                         Definitions_schemas
                                         .Conversation_run_detail
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "The record holds no such conversation, or the \
                         conversation no such run.";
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
                ( "500",
                  Ref (Author.file_ref Definitions_gateway.Internal_error.v) );
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
