open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "store-message"
    {
      get = None;
      put =
        Some
          {
            operation_id = "storeMessage";
            summary = "Store a message and add its turn";
            description =
              "The gateway's `PUT \
               /conversations/{conversationId}/turns/{turnId}`, forwarded \
               untouched, with the principal the gateway verified. The \
               Archivist makes the message a resource, whose id it derives \
               from the two ids of the path, stores the bytes at the place its \
               layout gives a message, and records the resource and then the \
               turn, each attributed to `Xynolog-Principal`. An upload sent \
               again under the same two ids, by the same principal with the \
               same fields and bytes, is answered as the first was, once what \
               a crash left undone is done. Its `instrument` is not compared: \
               the first recorded stands.";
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
                  Inline
                    {
                      name = "Xynolog-Principal";
                      in_ = Header;
                      required = true;
                      description =
                        Some
                          "The DID of the caller the gateway verified. The \
                           record attributes the message and the turn to it. \
                           Believed because only one of the knowledge base's \
                           own services can call this route.";
                      schema = Author.schema ~type_:[ String ] ~min_length:1 ();
                    };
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
                ( "200",
                  Inline
                    {
                      description =
                        "The message and its turn are recorded: by this \
                         upload, or by the first under its two ids.";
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
                        "`Xynolog-Principal` is missing; the body is not \
                         multipart/form-data, or not a MessageUpload (a field \
                         it requires is missing, or one is not what it must \
                         be); the format's base media type is not a \
                         SupportedMediaType; or `instrument` is not what it \
                         must be. The message names what is wrong. Nothing is \
                         stored or recorded.";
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
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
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
              ];
            limits = None;
          };
      post = None;
    }
