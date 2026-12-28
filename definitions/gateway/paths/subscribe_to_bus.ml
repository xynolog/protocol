open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "subscribe-to-bus"
    {
      get = None;
      put = None;
      post =
        Some
          {
            operation_id = "subscribeToBus";
            summary = "Subscribe to the Xynolog event bus (SSE)";
            description =
              "Opens a long-lived Server-Sent Events stream of the bus frames \
               the subscription matrix selects: `global` channels unscoped, \
               and each `scoped` entry's channels within its resource scope. \
               One connection holds any number of scopes up to the cap.\n\n\
               **Messages** are BusStreamMessage: `bus-event` messages \
               carrying a BusFrame, and `ping` heartbeats. Each `data:` is one \
               line.\n\n\
               **Order.** For each scoped entry, in the order the entries were \
               sent. One that carries a `lastEventId`: that scope's persisted \
               events after the watermark, on the entry's channels, in \
               sequence order — or a scoped `bus:resume-gap` when the \
               watermark cannot be honoured (for `retention-exceeded`, the gap \
               and then what the record still holds). One that carries none: a \
               `bus:resume-gap` for `no-last-event-id`, which stands at the \
               resource's last event, or just before the first live event that \
               has already arrived for the scope. Then every retained reply \
               named by `pendingReplies`. Then the live frames that arrived \
               meanwhile, less any persisted event that the replay already \
               delivered or the gap stands for. Then the live tail.\n\n\
               **Delivery.** A frame on a correlated channel (a registry \
               operation's result or failure) reaches only connections whose \
               `clientId` and principal emitted the request it answers; every \
               other frame reaches every connection subscribed to its channel \
               (and scope). Delivery is at most once; ids let a client dedup \
               (see BusEventMessage).\n\n\
               **Presence.** Opening the stream publishes `session:joined` and \
               closing it `session:left`, each `{participant: <the principal's \
               DID>, connectionId}`.\n\n\
               **Bounds.** A connection that has \
               `x-xynolog-limits.pendingWriteBytes` of frames written but not \
               yet taken by the client, or that receives more than \
               `replayBufferEvents` live frames before its catch-up ends, is \
               closed; the client reconnects with its watermarks and \
               `pendingReplies`.";
            tags = Some [ "Bus" ];
            security = [ [ ("bearerAuth", []) ] ];
            parameters =
              Some
                [
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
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
                                   Definitions_schemas.Bus_subscribe_request.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "200",
                  Inline
                    {
                      description = "The stream";
                      headers = None;
                      content =
                        Some
                          [
                            ( "text/event-stream",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Bus_stream_message
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ( "400",
                  Inline
                    {
                      description =
                        "The body is not JSON or does not match \
                         BusSubscribeRequest, or two scoped entries name the \
                         same scope.";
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
                ("401", Ref (Author.file_ref Unauthorized.v));
                ("413", Ref (Author.file_ref Payload_too_large.v));
                ("429", Ref (Author.file_ref Too_many_requests.v));
                ("500", Ref (Author.file_ref Internal_error.v));
                ("503", Ref (Author.file_ref At_capacity.v));
              ];
            limits =
              Some
                [
                  ("maxBodyBytes", Count 1048576);
                  ("heartbeatSeconds", Count 15);
                  ("replyRetentionSeconds", Count 60);
                  ("pendingWriteBytes", Count 16777216);
                  ("replayBufferEvents", Count 1000);
                  ( "streamsPerPrincipal",
                    Limits
                      [
                        ("baseline", Count 64);
                        ("roles", Limits [ ("xynolog-service", Unlimited) ]);
                      ] );
                  ("streamLeaseSeconds", Count 30);
                ];
          };
    }
