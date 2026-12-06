open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "get-resource-annotations"
    {
      get =
        Some
          {
            operation_id = "getResourceAnnotations";
            summary = "A resource's annotations";
            description =
              "Every annotation on the resource, with the people it mentions \
               named, and how many there are: what the gateway serves at its \
               own `GET /resources/{id}/annotations`, and what a service reads \
               directly. Never the bus's: a resource's annotations grow \
               without a bound.";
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
                      description = "The annotations.";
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
                                         .Get_annotations_response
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
