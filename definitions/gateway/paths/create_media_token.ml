open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "create-media-token"
    {
      get = None;
      put = None;
      post =
        Some
          {
            operation_id = "createMediaToken";
            summary = "Generate Media Token";
            description =
              "A short-lived, resource-scoped media token (see the \
               `mediaToken` scheme) for a `?token=` query parameter on `GET \
               /api/resources/{id}`, for `<img>`, media players, PDF.js and \
               download links, which are given an address and nothing else. It \
               reads any of the resource's representations. Requires a bearer \
               token.";
            tags = Some [ "Authentication" ];
            security = [ [ ("bearerAuth", []) ] ];
            parameters =
              Some
                [
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                ];
            request_body =
              Some
                {
                  required = true;
                  content =
                    [
                      ( "application/json",
                        {
                          schema =
                            Author.schema
                              ~ref_:
                                (Author.ref
                                   Definitions_schemas.Media_token_request.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "Media token generated";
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
                                         .Media_token_response
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ( "400",
                  Inline
                    {
                      description =
                        "The body is not JSON, or does not match \
                         MediaTokenRequest.";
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
                ("413", Ref (Author.file_ref Payload_too_large.v));
                ("429", Ref (Author.file_ref Too_many_requests.v));
                ("500", Ref (Author.file_ref Internal_error.v));
              ];
            limits = Some [ ("maxBodyBytes", Count 1048576) ];
          };
    }
