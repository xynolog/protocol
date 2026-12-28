open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "get-resource-json-ld"
    {
      get =
        Some
          {
            operation_id = "getResourceJsonLd";
            summary = "Get a resource's JSON-LD description";
            description =
              "The linked-data description of the resource: its descriptor, \
               all its annotations, and the annotations on other resources \
               that reference it — the Archivist's answer, proxied. This is \
               where the `Link: rel=\"describedby\"` header of every content \
               response points.";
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
                      description = "The resource's JSON-LD description";
                      headers =
                        Some
                          [
                            ( "Cache-Control",
                              {
                                description =
                                  "Annotations and references change, so a \
                                   cache must revalidate.";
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
                            ( "application/ld+json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas
                                         .Get_resource_response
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
