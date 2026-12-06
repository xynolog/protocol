open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "get-status"
    {
      get =
        Some
          {
            operation_id = "getStatus";
            summary = "Get Service Status";
            description = "Get service status and feature availability";
            tags = Some [ "General" ];
            security = [ [ ("bearerAuth", []) ] ];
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
                      description = "Service status information";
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
                                         Definitions_schemas.Status_response.v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Unauthorized.v));
                ("429", Ref (Author.file_ref Too_many_requests.v));
                ("500", Ref (Author.file_ref Internal_error.v));
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
