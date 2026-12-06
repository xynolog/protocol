open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "get-health"
    {
      get =
        Some
          {
            operation_id = "getHealth";
            summary = "Liveness";
            description =
              "Answers while the process serves. Public: the launcher probes \
               it before any credential exists.";
            tags = None;
            security = [];
            parameters = None;
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The Archivist serves.";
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
                                         Definitions_schemas.Archivist_health.v)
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
