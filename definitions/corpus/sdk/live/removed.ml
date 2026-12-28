open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "removed"
    {
      about =
        "an event saying an annotation is gone ends it: its observer is told \
         it is not found, with no request made; an observer arriving later \
         asks, and the service tells every observer the same (B13a)";
      source =
        "contract/CACHE-SEMANTICS.md B13a; \
         definitions/tables/client/refresh.ml mark:removed";
      planes = None;
      tier = Some Parity;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Listen;
              with_ =
                Some
                  [
                    ( "channels",
                      `List
                        [
                          `String "browse:resource-requested";
                          `String "browse:annotation-requested";
                          `String "browse:events-requested";
                          `String "gather:referenced-by-requested";
                          `String "browse:resources-requested";
                          `String "browse:entity-types-requested";
                          `String "browse:tag-schemas-requested";
                        ] );
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ( "timing",
                      `Assoc
                        [
                          ("busRequestTimeoutMs", `Int 5000);
                          ("invalidationWindowMs", `Int 100);
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ("lingerMs", `Int 50);
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          State { state = Open };
          Steps.stream_waits;
          Observe
            {
              observe =
                {
                  query = "annotation";
                  resource = Some (`Assoc [ ("$var", `String "r1") ]);
                  annotation = Some (`Assoc [ ("$var", `String "a1") ]);
                  conversation = None;
                  run = None;
                  search = None;
                  filters = None;
                };
              as_ = "a";
            };
          Bus_fetch
            {
              fetch = "browse:annotation-requested";
              payload =
                Some
                  (`Assoc
                     [
                       ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                       ("annotationId", `Assoc [ ("$var", `String "a1") ]);
                     ]);
              as_ = "d1";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:annotation-result");
                    ("correlationId", `Assoc [ ("$var", `String "d1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ( "annotation",
                                  `Assoc
                                    [
                                      ( "@context",
                                        `String
                                          "http://www.w3.org/ns/anno.jsonld" );
                                      ("type", `String "Annotation");
                                      ("id", `Assoc [ ("$var", `String "a1") ]);
                                      ("motivation", `String "highlighting");
                                      ( "target",
                                        `Assoc
                                          [
                                            ( "source",
                                              `Assoc [ ("$var", `String "r1") ]
                                            );
                                          ] );
                                      ( "created",
                                        `String "2026-01-01T00:00:00.000Z" );
                                    ] );
                                ("resource", `Null);
                                ("resolvedResource", `Null);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "a";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ( "value",
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `Assoc [ ("$var", `String "a1") ]);
                          ("motivation", `String "highlighting");
                          ( "target",
                            `Assoc
                              [ ("source", `Assoc [ ("$var", `String "r1") ]) ]
                          );
                          ("created", `String "2026-01-01T00:00:00.000Z");
                        ] );
                  ];
            };
          Steps.stream_comes;
          Scopes { scopes = [ `Assoc [ ("$var", `String "r1") ] ] };
          Steps.asks_for_annotation "told";
          Steps.annotation_is ~correlation:"told" (Steps.mark "highlighting");
          Steps.at_rest;
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("channel", `String "mark:removed");
                    ("sequence", `Int 1);
                    ("live", `Bool true);
                    ( "payload",
                      `Assoc
                        [ ("annotationId", `Assoc [ ("$var", `String "a1") ]) ]
                    );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "a";
              state =
                `Assoc
                  [
                    ("status", `String "failed");
                    ("error", `Assoc [ ("code", `String "bus.not-found") ]);
                  ];
            };
          Quiet { quiet = 300 };
          Observe
            {
              observe =
                {
                  query = "annotation";
                  resource = Some (`Assoc [ ("$var", `String "r1") ]);
                  annotation = Some (`Assoc [ ("$var", `String "a1") ]);
                  conversation = None;
                  run = None;
                  search = None;
                  filters = None;
                };
              as_ = "b";
            };
          Reaches
            { reaches = "a"; state = `Assoc [ ("status", `String "pending") ] };
          Bus_fetch
            {
              fetch = "browse:annotation-requested";
              payload =
                Some
                  (`Assoc
                     [
                       ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                       ("annotationId", `Assoc [ ("$var", `String "a1") ]);
                     ]);
              as_ = "d2";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:annotation-failed");
                    ("correlationId", `Assoc [ ("$var", `String "d2") ]);
                    ( "payload",
                      `Assoc
                        [
                          ("message", `String "no such annotation");
                          ("code", `String "not-found");
                        ] );
                  ];
              turned_away = None;
            };
          Bus_fetch
            {
              fetch = "browse:annotation-requested";
              payload =
                Some
                  (`Assoc
                     [
                       ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                       ("annotationId", `Assoc [ ("$var", `String "a1") ]);
                     ]);
              as_ = "d3";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:annotation-failed");
                    ("correlationId", `Assoc [ ("$var", `String "d3") ]);
                    ( "payload",
                      `Assoc
                        [
                          ("message", `String "no such annotation");
                          ("code", `String "not-found");
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "a";
              state =
                `Assoc
                  [
                    ("status", `String "failed");
                    ("error", `Assoc [ ("code", `String "bus.not-found") ]);
                  ];
            };
          Reaches
            {
              reaches = "b";
              state =
                `Assoc
                  [
                    ("status", `String "failed");
                    ("error", `Assoc [ ("code", `String "bus.not-found") ]);
                  ];
            };
          Quiet { quiet = 300 };
        ];
    }
