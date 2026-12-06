open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "frame-trace"
    {
      about =
        "a client with no tracer installed delivers a frame sent in no trace \
         in none, and a frame sent in a trace in that trace, its context as it \
         was sent";
      source =
        "contract/EVENT-BUS.md § Trace context on a relayed frame; \
         specs/src/client/types/Delivered.json";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ("channels", `List [ `String "beckon:focus" ]);
                    ( "timing",
                      `Assoc
                        [ ("reconnectMs", `Int 50); ("lazyRemoveMs", `Int 50) ]
                    );
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /bus/subscribe";
              at = Some Live;
              status = Some 200;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                       ("global", `List [ `String "beckon:focus" ]);
                       ("scoped", `List []);
                       ("pendingReplies", `List []);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          State { state = Open };
          Driver
            {
              driver = "listen";
              with_ = Some [ ("channel", `String "beckon:focus") ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "beckon:focus");
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "a-1");
                          ("resourceId", `String "res-1");
                        ] );
                  ];
              turned_away = None;
            };
          Frame
            {
              frame = "beckon:focus";
              is =
                `Assoc
                  [
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "a-1");
                          ("resourceId", `String "res-1");
                          ("_userId", `Assoc [ ("$var", `String "participant") ]);
                          ( "_roles",
                            `Assoc [ ("$var", `String "participantRoles") ] );
                        ] );
                  ];
            };
          Backend
            {
              backend = Carry;
              with_ =
                Some
                  [
                    ( "frame",
                      `Assoc
                        [
                          ("channel", `String "beckon:focus");
                          ( "payload",
                            `Assoc
                              [
                                ("annotationId", `String "a-2");
                                ("resourceId", `String "res-1");
                                ( "_userId",
                                  `Assoc [ ("$var", `String "participant") ] );
                                ( "_roles",
                                  `Assoc
                                    [ ("$var", `String "participantRoles") ] );
                                ( "_trace",
                                  `Assoc
                                    [
                                      ( "traceparent",
                                        `String
                                          "00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01"
                                      );
                                    ] );
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Frame
            {
              frame = "beckon:focus";
              is =
                `Assoc
                  [
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "a-2");
                          ("resourceId", `String "res-1");
                          ("_userId", `Assoc [ ("$var", `String "participant") ]);
                          ( "_roles",
                            `Assoc [ ("$var", `String "participantRoles") ] );
                        ] );
                    ( "trace",
                      `Assoc
                        [
                          ( "traceparent",
                            `String
                              "00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01"
                          );
                        ] );
                  ];
            };
        ];
    }
