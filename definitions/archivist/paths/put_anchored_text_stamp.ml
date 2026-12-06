open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "put-anchored-text-stamp"
    {
      get = None;
      put =
        Some
          {
            operation_id = "putAnchoredTextStamp";
            summary = "State the anchored-text store's stamp";
            description =
              "State the stamp the store's entries are taken under: which PDF \
               reader and which OCR engine derive them. From then on an entry \
               stored under another stamp is answered to no reader and is not \
               listed; nothing is deleted. The stamp is kept across restarts. \
               Stated by the Smelter when it starts, before it reads, lists or \
               writes an entry.";
            tags = None;
            security = [ [ ("serviceAccount", []) ] ];
            parameters = None;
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
                                   Definitions_schemas.Anchored_text_stamp.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "204",
                  Inline
                    { description = "Stated."; headers = None; content = None }
                );
                ( "400",
                  Inline
                    {
                      description = "The body is no `AnchoredTextStamp`.";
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
                ( "413",
                  Ref (Author.file_ref Definitions_gateway.Payload_too_large.v)
                );
                ( "500",
                  Ref (Author.file_ref Definitions_gateway.Internal_error.v) );
              ];
            limits = Some [ ("maxBodyBytes", Count 4096) ];
          };
      post = None;
    }
