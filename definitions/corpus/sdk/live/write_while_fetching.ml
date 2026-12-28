open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "write-while-fetching"
    {
      about =
        "an event that carries an annotation writes it while the annotation's \
         requests are unanswered, the first and the one made when the stream \
         first carries the resource's scope. They are let go of: their \
         answers, coming later, are not written, and nothing more is asked \
         (B13b, B9, B13)";
      source =
        "contract/CACHE-SEMANTICS.md B13b; \
         definitions/tables/client/refresh.ml mark:body-updated";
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
          Scopes { scopes = [ `Assoc [ ("$var", `String "r1") ] ] };
          Steps.asks_for_annotation "d2";
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("channel", `String "mark:body-updated");
                    ("sequence", `Int 1);
                    ("live", `Bool true);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `Assoc [ ("$var", `String "a1") ]);
                          ("operations", `List []);
                        ] );
                    ( "enriched",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `Assoc [ ("$var", `String "a1") ]);
                                ("motivation", `String "commenting");
                                ( "target",
                                  `Assoc
                                    [
                                      ( "source",
                                        `Assoc [ ("$var", `String "r1") ] );
                                    ] );
                                ("created", `String "2026-01-01T00:00:00.000Z");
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
                          ("motivation", `String "commenting");
                          ( "target",
                            `Assoc
                              [ ("source", `Assoc [ ("$var", `String "r1") ]) ]
                          );
                          ("created", `String "2026-01-01T00:00:00.000Z");
                        ] );
                  ];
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
          Steps.annotation_is ~correlation:"d2" (Steps.mark "highlighting");
          Quiet { quiet = 300 };
          Holds
            {
              holds = "a";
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
                          ("motivation", `String "commenting");
                          ( "target",
                            `Assoc
                              [ ("source", `Assoc [ ("$var", `String "r1") ]) ]
                          );
                          ("created", `String "2026-01-01T00:00:00.000Z");
                        ] );
                  ];
            };
        ];
    }
