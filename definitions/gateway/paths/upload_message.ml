open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "upload-message"
    {
      get = None;
      put =
        Some
          {
            operation_id = "uploadMessage";
            summary = "Add a turn with its message";
            description =
              "Upload a message's bytes with its name and media type, as \
               multipart/form-data, and add it to a conversation as a turn. \
               The gateway forwards the upload untouched to the Archivist, \
               which makes the message a resource, chooses where its file \
               goes, and records the resource and then the turn, both for the \
               caller the gateway verified. The message's resource id comes \
               back with 202. A conversation begins with its first turn, so an \
               upload under a `conversationId` the knowledge base does not \
               hold begins one.\n\n\
               **The two ids.** The sender chooses both. Under them the same \
               upload may be sent any number of times: it is recorded once, \
               and every later one is answered as the first was, and finishes \
               what a crash left half done. Another upload under the same two \
               ids is refused 422. It carries no `Idempotency-Key`, since the \
               path is its name.\n\n\
               A turn whose message is a resource already there has no bytes \
               to send, and is `yield:add-turn` on the bus. Bytes travel on \
               this HTTP request, never on the bus.";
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
                      description =
                        Some "The conversation the turn joins, or begins.";
                      schema =
                        Author.schema
                          ~ref_:
                            (Author.ref Definitions_schemas.Conversation_id.v)
                          ();
                    };
                  Inline
                    {
                      name = "turnId";
                      in_ = Path;
                      required = true;
                      description = Some "The turn's own id in it.";
                      schema =
                        Author.schema
                          ~ref_:(Author.ref Definitions_schemas.Turn_id.v)
                          ();
                    };
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                ];
            request_body =
              Some
                {
                  required = true;
                  content =
                    [
                      ( "multipart/form-data",
                        {
                          schema =
                            Author.schema
                              ~ref_:
                                (Author.ref Definitions_schemas.Message_upload.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "202",
                  Inline
                    {
                      description =
                        "The message is a resource, and the turn is in the \
                         conversation";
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
                                         .Create_resource_response
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ( "400",
                  Inline
                    {
                      description =
                        "The body is not multipart/form-data, or not a \
                         MessageUpload (a field it requires is missing, or one \
                         is not what it must be); the format's base media type \
                         is not a SupportedMediaType; or `instrument` is not \
                         what it must be. The message names what is wrong. \
                         Nothing is stored or recorded. A path whose \
                         `{conversationId}` or `{turnId}` is not what its kind \
                         of id is, is refused here too.";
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
                ("401", Ref (Author.file_ref Unauthorized.v));
                ( "409",
                  Inline
                    {
                      description =
                        "The conversation cannot take the turn as it stands: \
                         `priorTurnId` names no turn of it, or `runId` no run \
                         of it that is open, or the turn does not come after \
                         the one its run answers. The message says which. \
                         Nothing is stored or recorded. Final.";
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
                ( "422",
                  Inline
                    {
                      description =
                        "The conversation holds a turn under this id that is \
                         another: of another sender, of other fields, or with \
                         other bytes. Nothing is stored or recorded. Final.";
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
                  Inline
                    {
                      description =
                        "The message could not be stored, or the record \
                         refused the message or the turn; the message says \
                         why. A message recorded without its turn gets it when \
                         the upload is sent again.";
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
              ];
            limits = None;
          };
      post = None;
    }
