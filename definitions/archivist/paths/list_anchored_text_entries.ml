open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "list-anchored-text-entries"
    {
      get =
        Some
          {
            operation_id = "listAnchoredTextEntries";
            summary = "The anchored-text store's keys";
            description =
              "The checksum of every set of bytes whose anchored text the \
               store holds under the stamp last stated. Entries stored under \
               another stamp are not listed. Read by the Smelter, to plan what \
               it derives when it starts.";
            tags = None;
            security = [ [ ("serviceAccount", []) ] ];
            parameters = None;
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The keys.";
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
                                         .Anchored_text_entries
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "500",
                  Ref (Author.file_ref Definitions_gateway.Internal_error.v) );
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
