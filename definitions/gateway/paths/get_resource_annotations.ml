open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "get-resource-annotations"
    {
      get =
        Some
          {
            operation_id = "getResourceAnnotations";
            summary = "Get a resource's annotations";
            description =
              "Every annotation on the resource, with people named, and how \
               many there are: the Archivist's answer, passed through as it \
               arrives. This is a read of content, so it is here and not on \
               the bus: a resource's annotations grow without a bound, and a \
               bus message has one.";
            tags = Some [ "Resources" ];
            security = [ [ ("bearerAuth", []) ] ];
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
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The resource's annotations";
                      headers =
                        Some
                          [
                            ( "Cache-Control",
                              {
                                description =
                                  "Annotations change, so a cache must \
                                   revalidate.";
                                required = true;
                                schema =
                                  Author.schema ~type_:[ String ]
                                    ~enum:[ String_literal "no-cache" ]
                                    ();
                              } );
                          ];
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
                                         .Get_annotations_response
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "The knowledge base has no such resource, or the \
                         path's `{id}` is not a `ResourceId` and so names \
                         none.";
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
