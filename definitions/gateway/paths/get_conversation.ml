open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "get-conversation"
    {
      get =
        Some
          {
            operation_id = "getConversation";
            summary = "Get a conversation";
            description =
              "A conversation's turns, and the runs of a model over it with \
               how each stands, with people named: the Archivist's answer, \
               passed through as it arrives. It holds no message's words, \
               which are its resource's content, and no tool call, which is \
               its run's. A conversation grows without a bound, and a bus \
               message has one, so this read is here and not on the bus.";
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
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The conversation";
                      headers =
                        Some
                          [
                            ( "Cache-Control",
                              {
                                description =
                                  "A conversation grows, so a cache must \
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
                                         Definitions_schemas.Conversation.v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "The knowledge base has no such conversation, or the \
                         path's `{conversationId}` is not a `ConversationId` \
                         and so names none.";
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
