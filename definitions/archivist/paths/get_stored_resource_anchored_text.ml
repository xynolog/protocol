open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "get-stored-resource-anchored-text"
    {
      get =
        Some
          {
            operation_id = "getStoredResourceAnchoredText";
            summary = "The anchored-text entry stored for a resource's content";
            description =
              "The entry stored for the resource's content, as it is stored, \
               when it is stored under the stamp last stated. The query states \
               the checksum of the content the caller read; content that has \
               changed since is a 409, never another content's entry. Answered \
               at once: unlike `GET /resources/{id}/anchored-text`, it never \
               waits for the Smelter. Read by the Smelter, before it derives a \
               text, to find whether it has already.";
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
                  Inline
                    {
                      name = "contentChecksum";
                      in_ = Query;
                      required = true;
                      description =
                        Some
                          "The SHA-256 of the content the caller read, as 64 \
                           lower-case hexadecimal digits.";
                      schema =
                        Author.schema ~type_:[ String ]
                          ~pattern:"^[0-9a-f]{64}$" ();
                    };
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The entry.";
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
                                         Definitions_schemas.Anchored_text_entry
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ( "400",
                  Inline
                    {
                      description =
                        "The query states no checksum, or one that is not 64 \
                         lower-case hexadecimal digits.";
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
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "The record holds no such resource, or no entry is \
                         stored for its content under the stamp last stated; \
                         `error` says which.";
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
                ( "409",
                  Inline
                    {
                      description =
                        "The resource's first representation has other content \
                         than the checksum the query states, or none; `error` \
                         names the checksum it has.";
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
