open Schema

let v =
  Author.path_item Gateway "get-open-api-document"
    {
      get =
        Some
          {
            operation_id = "getOpenApiDocument";
            summary = "The OpenAPI document";
            description =
              "This document, as the running gateway serves it: `info.version` \
               is the running build's version, and `servers` names this \
               gateway's public URL. Public.";
            tags = Some [ "System" ];
            security = [];
            parameters =
              Some
                [
                  Ref (Author.file_ref Components.Parameters.Traceparent.v);
                  Ref (Author.file_ref Components.Parameters.Tracestate.v);
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The OpenAPI 3.0 document";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema ~type_:[ Object ]
                                    ~required:[ "openapi"; "info"; "paths" ]
                                    ~properties:
                                      [
                                        ( "openapi",
                                          Author.schema ~type_:[ String ] () );
                                        ( "info",
                                          Author.schema ~type_:[ Object ] () );
                                        ( "paths",
                                          Author.schema ~type_:[ Object ] () );
                                      ]
                                    ();
                              } );
                          ];
                    } );
                ( "500",
                  Ref (Author.file_ref Components.Responses.Internal_error.v) );
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
