open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "get-resource-representation-with-media-token"
    {
      get =
        Some
          {
            operation_id = "getResourceRepresentationWithMediaToken";
            summary =
              "Get a resource's stored representation (browser-friendly alias)";
            description =
              "Identical pipe to GET /resources/{id} — verbatim bytes, of the \
               display or of the representation `checksum` names, stored media \
               type in Content-Type, Accept never read. Exists only as the \
               auth affordance for `<img>` / PDF.js / download links, which \
               cannot carry Authorization headers: the `?token=` media token \
               rides along automatically.";
            tags = Some [ "Resources" ];
            security = [ [ ("bearerAuth", []) ]; [ ("mediaToken", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "id";
                      in_ = Path;
                      required = true;
                      description = None;
                      schema =
                        Author.schema
                          ~ref_:(Author.ref Definitions_schemas.Resource_id.v)
                          ();
                    };
                  Inline
                    {
                      name = "checksum";
                      in_ = Query;
                      required = false;
                      description =
                        Some
                          "Which of the resource's representations to answer, \
                           by the `checksum` its description gives it. Absent, \
                           the display. One that is no representation's, or no \
                           checksum, names none.";
                      schema = Author.schema ~type_:[ String ] ();
                    };
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description =
                        "The stored representation's bytes, verbatim, with the \
                         stored media type as Content-Type \
                         (`application/octet-stream` when none is recorded).";
                      headers =
                        Some Get_resource_representation.link_and_cache_control;
                      content =
                        Some
                          [
                            ( "*/*",
                              {
                                schema =
                                  Author.schema ~type_:[ String ] ~format:Binary
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "`Resource not found` when the knowledge base has no \
                         such resource, or the path's `{id}` is not a \
                         `ResourceId` and so names none; `Resource \
                         representation not found` when it has the resource \
                         but not its bytes, or no representation with that \
                         `checksum`.";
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
                ("500", Ref (Author.file_ref Internal_error.v));
                ("503", Ref (Author.file_ref Service_unavailable.v));
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
