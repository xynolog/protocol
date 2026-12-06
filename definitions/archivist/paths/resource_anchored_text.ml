open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "resource-anchored-text"
    {
      get =
        Some
          {
            operation_id = "getResourceAnchoredText";
            summary = "A resource's anchored text";
            description =
              "The text extracted from the resource's content with where each \
               run of it is on a page, as the Smelter stored it under the \
               content's checksum: what the gateway serves at its own `GET \
               /resources/{id}/anchored-text`. The answer is always one of the \
               members of `AnchoredTextAnswer`, and `kind` says which: the \
               text, a stored decline, or why there is none. A resource whose \
               media type has no derived text is answered `no-map` at once, \
               and the store is not read. With no entry stored for one that \
               has, the Archivist waits for the Smelter to say it has settled \
               that content (`smelt:settled`) before it answers, for at most \
               `x-xynolog-limits.settleWaitSeconds`, shorter than the \
               `readSeconds` a caller gives each part of an answer. A resource \
               the record does not hold, and one whose content has no \
               checksum, is answered `unknown`. It never runs an extractor.";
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
                      description =
                        "The anchored text, a stored decline, or why there is \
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
                                         Definitions_schemas
                                         .Anchored_text_answer
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "500",
                  Ref (Author.file_ref Definitions_gateway.Internal_error.v) );
              ];
            limits = Some [ ("settleWaitSeconds", Count 15) ];
          };
      put =
        Some
          {
            operation_id = "putResourceAnchoredText";
            summary = "Store a resource's anchored text";
            description =
              "Store what the Smelter derived from the bytes of this resource, \
               under their checksum: every resource whose bytes those are has \
               it then. The entry is written whole, beside its name and moved \
               onto it, and replaces one stored under the same checksum. The \
               resource's first representation must have these bytes: content \
               that changed while it was read is derived again from what it is \
               now. Called by the Smelter only; no client writes anchored \
               text.";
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
            request_body =
              Some
                {
                  required = true;
                  content =
                    [
                      ( "application/json",
                        {
                          schema =
                            Author.schema
                              ~ref_:
                                (Author.ref
                                   Definitions_schemas.Anchored_text_write.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "204",
                  Inline
                    { description = "Stored."; headers = None; content = None }
                );
                ( "400",
                  Inline
                    {
                      description = "The body is no `AnchoredTextWrite`.";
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
                ( "409",
                  Inline
                    {
                      description =
                        "The resource's first representation has other bytes \
                         than the checksum the write states, or none; `error` \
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
                ( "413",
                  Ref (Author.file_ref Definitions_gateway.Payload_too_large.v)
                );
                ( "500",
                  Ref (Author.file_ref Definitions_gateway.Internal_error.v) );
              ];
            limits = Some [ ("maxBodyBytes", Count 268435456) ];
          };
      post = None;
    }
