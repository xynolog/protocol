open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "emit-on-bus"
    {
      get = None;
      put = None;
      post =
        Some
          {
            operation_id = "emitOnBus";
            summary = "Emit an event on the bus";
            description =
              "Publishes one frame. The channel must be one the bus registry \
               declares, and the payload must match the schema its entry \
               names.\n\n\
               **Who may emit.** The registry's `mayEmit` names, for each \
               channel, who may emit it: any principal, a principal whose \
               token carries one role, or nobody. An operation's result and \
               failure need the role `mayEmit.replies` names, unless another \
               role lists them, and a channel that never leaves a process is \
               emitted by nobody. An emit on a channel nobody emits is refused \
               400, and one by a principal without the channel's role 403, \
               before its payload is read. Whether a request is then granted \
               is the service's that answers it.\n\n\
               **Identity.** The verified holder's DID is written to the \
               payload as `_userId` and the token's roles as `_roles`, \
               replacing anything the caller put there. `_userId` is the only \
               identity fact an event carries: who requested a piece of work \
               is derived by the knowledge base from the job a write cites.\n\n\
               **Profile.** When the channel is one whose registry `effect` \
               writes, and the holder's token carries `name`, a person's or an \
               agent's, the gateway also publishes `principal:profile` \
               `{_userId, name}`. Nobody else may emit it: what a principal is \
               called is its issuer's to say.\n\n\
               **A key.** Every emit carries an `Idempotency-Key`: the \
               client's name for it, a new one for each emit and the same on \
               every attempt at it. A key is its principal's: another \
               principal's key of the same text is another key. Once an emit \
               has an outcome another attempt would get again (an acceptance, \
               or a refusal other than 401, 403, 429 and 503), the gateway \
               holds its key for `x-xynolog-limits.idempotencySeconds`, on \
               every replica, and an emit with that key is not carried out \
               again. With the body the key was first sent with, it is \
               answered as the first was, status and body; with another body, \
               it is refused 422. One that arrives while the first is still \
               being carried out waits for it, then is answered the same way; \
               a first attempt that has not settled within `emitTimeoutMs` \
               (definitions/tables/client/timing.ml) is taken as never carried \
               out. A refusal another attempt may not get holds nothing, so \
               the attempt after it is carried out afresh.\n\n\
               **Claims.** On a registry operation's request carrying a \
               `correlationId`, the emit claims that id for (`clientId`, \
               principal) before it is published, so the reply reaches only \
               that client (see `POST /bus/subscribe`). A live id cannot be \
               claimed twice (409); a repeat of the request that claimed it is \
               answered by its key before it reaches its claim, so a 409 is \
               another request reusing a live id. A claim whose request then \
               cannot be published is let go with the 503, so the attempt \
               after it may claim the id again. A client may have as many \
               unanswered requests as `BusSubscribeRequest.pendingReplies` may \
               name (its `maxItems`); one more is refused with 429 until a \
               reply arrives or a claim expires after \
               `x-xynolog-limits.claimSeconds`.\n\n\
               **An unanswerable request.** When a registry operation's \
               request with a `correlationId` reaches no subscriber, the \
               gateway publishes the operation's failure channel itself, with \
               the request's own fields, `code: \"peer-unavailable\"` and a \
               message, so the caller learns at once that the service that \
               answers it is not connected. It does so on every signal plane: \
               one that counts subscribers sees the zero, and a broker answers \
               a request nothing subscribes to with its own no-responders \
               status. Every subscription on a request's subject is some \
               replica's client stream, so on a broker the zero holds across \
               replicas.\n\n\
               Returns 202 once the frame is published; what it causes happens \
               asynchronously.";
            tags = Some [ "Bus" ];
            security = [ [ ("bearerAuth", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "Idempotency-Key";
                      in_ = Header;
                      required = true;
                      description =
                        Some
                          "The client's own name for this emit: a new one for \
                           each emit, and the same on every attempt at it, \
                           whether its credential was renewed or not. The \
                           gateway answers a repeat by it (above).";
                      schema =
                        Author.schema ~type_:[ String ] ~min_length:1
                          ~max_length:255 ();
                    };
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
                                   Definitions_schemas.Bus_emit_request.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "202",
                  Inline
                    {
                      description =
                        "Event accepted and published. The body reports how \
                         many subscribers the target subject had at dispatch; \
                         zero means the signal reached nobody. On a broker \
                         signal plane the gateway cannot count, and the count \
                         is absent, except for an unanswerable request \
                         (above): the broker reports that nothing subscribes, \
                         and the body states zero.";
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
                                         Definitions_schemas.Bus_emit_accepted.v)
                                    ();
                              } );
                          ];
                    } );
                ( "400",
                  Inline
                    {
                      description =
                        "The body is not JSON or does not match \
                         BusEmitRequest; the channel is not in the registry, \
                         or is one no principal may emit through the gateway; \
                         the payload does not match the channel's schema; a \
                         registry operation's request carries a correlationId \
                         and no clientId; or the emit carries no \
                         `Idempotency-Key`, or one that is not 1 to 255 \
                         characters.";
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
                ( "403",
                  Inline
                    {
                      description =
                        "The channel is one only a principal holding a role \
                         may emit, and the token does not carry it. Nothing is \
                         published, and the key is not held: once the \
                         principal holds the role, the same emit under the \
                         same key is carried out.";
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
                        "The correlationId is already claimed and its claim \
                         has not expired.";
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
                ("413", Ref (Author.file_ref Payload_too_large.v));
                ( "422",
                  Inline
                    {
                      description =
                        "The `Idempotency-Key` names an emit the gateway holds \
                         whose body was another: a key used for two different \
                         emits. Nothing is published. Final: the same key with \
                         the same body is refused again.";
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
                ( "503",
                  Inline
                    {
                      description =
                        "The signal plane's broker is not connected, or went \
                         away while the gateway recorded the emit's claim or \
                         key. The event is refused rather than accepted: a \
                         frame handed to a disconnected broker client is \
                         discarded when it reconnects. Retry once the broker \
                         is back; the emit's key makes the retry safe.";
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
            limits =
              Some
                [
                  ("maxBodyBytes", Count 4194304);
                  ("claimSeconds", Count 900);
                  ("idempotencySeconds", Count 600);
                  ( "emitsPerPrincipal",
                    Limits
                      [
                        ( "baseline",
                          Limits
                            [ ("perSecond", Count 100); ("burst", Count 500) ]
                        );
                        ( "roles",
                          Limits
                            [
                              ("xynolog-service", Unlimited);
                              ("xynolog-worker", Unlimited);
                            ] );
                      ] );
                ];
          };
    }
