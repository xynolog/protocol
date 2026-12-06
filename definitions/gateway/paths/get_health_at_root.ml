open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "get-health-at-root"
    {
      get =
        Some
          {
            operation_id = "getHealthAtRoot";
            summary = "Health Check at the root";
            description =
              "The check GET /api/health makes, served at / so a person who \
               types the host gets an answer rather than a 404.";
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
                      description = "Health status of the API";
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
                                         Definitions_schemas.Health_response.v)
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
