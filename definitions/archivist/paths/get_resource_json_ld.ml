open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "get-resource-json-ld"
    {
      get =
        Some
          {
            operation_id = "getResourceJsonLd";
            summary = "A resource's linked-data description";
            description =
              "The descriptor, its annotations, and the annotations elsewhere \
               that reference it — what the gateway serves at its own `GET \
               /resources/{id}/jsonld`.";
            tags = None;
            security = [ [ ("serviceAccount", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "id";
                      in_ = Path;
                      required = true;
                      description = Some "The resource, percent-encoded.";
                      schema =
                        Author.schema
                          ~ref_:(Author.ref Definitions_schemas.Resource_id.v)
                          ();
                    };
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The description.";
                      headers = None;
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
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "404",
                  Inline
                    {
                      description = "The record holds no such resource.";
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
                ( "500",
                  Ref (Author.file_ref Definitions_gateway.Internal_error.v) );
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
