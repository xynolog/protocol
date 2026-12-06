open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "get-protected-resource-metadata"
    {
      get =
        Some
          {
            operation_id = "getProtectedResourceMetadata";
            summary = "Protected Resource Metadata";
            description =
              "OAuth 2.0 Protected Resource Metadata (RFC 9728): the \
               authorization server whose tokens this knowledge base accepts, \
               and how a bearer token reaches it. Public — a client reads it \
               before it has any token.";
            tags = Some [ "System" ];
            security = [];
            parameters =
              Some
                [
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The resource's metadata.";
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
                                         .Protected_resource_metadata
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ("500", Ref (Author.file_ref Internal_error.v));
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
