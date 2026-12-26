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
               display or of the representation `checksum` names, whole or a \
               range of them, stored media type in Content-Type, Accept never \
               read. Exists only as the auth affordance for `<img>`, media \
               players, PDF.js and download links, which are given an address \
               and nothing else: the `?token=` media token rides along \
               automatically. A read with a media token names the token's own \
               `checksum`, and is refused 401 when it names another or none, \
               whatever bearer token comes beside it.";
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
                           checksum, names none. With a media token, the \
                           `checksum` the token was asked for.";
                      schema = Author.schema ~type_:[ String ] ();
                    };
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                  Get_resource_representation.range;
                  Get_resource_representation.if_range;
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Get_resource_representation.(
                    whole link_and_cache_control whole_description) );
                ( "206",
                  Get_resource_representation.(
                    part link_and_cache_control part_description) );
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
                ("416", Ref (Author.file_ref Range_not_satisfiable.v));
                ("429", Ref (Author.file_ref Too_many_requests.v));
                ("500", Ref (Author.file_ref Internal_error.v));
                ("503", Ref (Author.file_ref Service_unavailable.v));
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
