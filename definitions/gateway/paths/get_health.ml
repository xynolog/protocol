open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "get-health"
    {
      get =
        Some
          {
            operation_id = "getHealth";
            summary = "Health Check";
            description =
              "Check if the API is operational. GET / makes the same check.";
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
