open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "list-streams"
    {
      get =
        Some
          {
            operation_id = "listStreams";
            summary = "Every stream of the event log, and where each stands";
            description =
              "Every stream the event log holds, of whatever kind, by its \
               name, with the sequence number of its last event. One with no \
               event is not listed. A service that follows the record reads it \
               as it starts and each time its stream opens again, and reads on \
               only the streams that moved.";
            tags = None;
            security = [ [ ("serviceAccount", []) ] ];
            parameters = None;
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The streams.";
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
                                         .Archivist_streams_response
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "500",
                  Inline
                    {
                      description = "The event log could not be read.";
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
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
