open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "get-resource-events"
    {
      get =
        Some
          {
            operation_id = "getResourceEvents";
            summary =
              "One stream's events from one sequence number, a page at a time";
            description =
              "The events of one stream whose sequence number is at least \
               `fromSequence`, in log order: at most \
               `x-xynolog-limits.maxEvents` of them, with the sequence number \
               of the stream's last event. A reader that wants every event \
               from there asks again from the sequence after the last one it \
               was given, until it has the last. A stream is a resource's, or \
               `__system__`, the knowledge base's own. The one read of the \
               event log by position this surface serves: the gateway reads it \
               to replay a scope a subscriber resumes, and a service that \
               follows the record reads it to take what its stream did not \
               deliver.";
            tags = None;
            security = [ [ ("serviceAccount", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "resourceId";
                      in_ = Path;
                      required = true;
                      description =
                        Some
                          "The resource whose stream is read, or `__system__` \
                           for the knowledge base's own; percent-encoded.";
                      schema =
                        Author.schema
                          ~ref_:(Author.ref Definitions_schemas.Resource_id.v)
                          ();
                    };
                  Inline
                    {
                      name = "fromSequence";
                      in_ = Query;
                      required = true;
                      description =
                        Some "The first sequence number wanted, inclusive.";
                      schema =
                        Author.schema ~type_:[ Integer ] ~minimum:1.
                          ~maximum:9007199254740991. ();
                    };
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description =
                        "The events, possibly none, and the stream's last \
                         sequence number.";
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
                                         .Archivist_events_response
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ( "400",
                  Inline
                    {
                      description =
                        "No resource, or `fromSequence` is not an integer of \
                         at least 1.";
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
                ( "500",
                  Inline
                    {
                      description = "The stream could not be read.";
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
            limits = Some [ ("maxEvents", Count 1000) ];
          };
      put = None;
      post = None;
    }
