open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "get-conversation"
    {
      get =
        Some
          {
            operation_id = "getConversation";
            summary = "A conversation";
            description =
              "A conversation's turns and runs, as its log adds them up, with \
               the people it mentions named: what the gateway serves at its \
               own `GET /conversations/{conversationId}`. Never the bus's: a \
               conversation grows without a bound.";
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
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The conversation.";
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
                                         Definitions_schemas.Conversation.v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "404",
                  Inline
                    {
                      description = "The record holds no such conversation.";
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
