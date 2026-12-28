open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "patch-while-fetching"
    {
      about =
        "an event that carries an annotation, heard while its resource's \
         annotation list is first asked for, is patched into what that request \
         answers: neither the answer nor the event is lost, and nothing more \
         is asked (B13b)";
      source =
        "contract/CACHE-SEMANTICS.md B13b; \
         definitions/tables/client/refresh.ml mark:body-updated";
      planes = None;
      tier = Some Parity;
      telemetry = None;
      steps =
        [
          Let
            {
              let_ =
                [
                  ( "original",
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `Assoc [ ("$var", `String "a1") ]);
                        ("motivation", `String "highlighting");
                        ( "target",
                          `Assoc
                            [ ("source", `Assoc [ ("$var", `String "r1") ]) ] );
                        ("created", `String "2026-01-01T00:00:00.000Z");
                      ] );
                  ( "updated",
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `Assoc [ ("$var", `String "a1") ]);
                        ("motivation", `String "commenting");
                        ( "target",
                          `Assoc
                            [ ("source", `Assoc [ ("$var", `String "r1") ]) ] );
                        ("created", `String "2026-01-01T00:00:00.000Z");
                      ] );
                  ( "added",
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `Assoc [ ("$var", `String "a2") ]);
                        ("motivation", `String "highlighting");
                        ( "target",
                          `Assoc
                            [ ("source", `Assoc [ ("$var", `String "r1") ]) ] );
                        ("created", `String "2026-01-01T00:00:00.000Z");
                      ] );
                ];
            };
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
          Backend
            {
              backend = Annotations;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ( "annotations",
                      `Assoc
                        [
                          ( "annotations",
                            `List [ `Assoc [ ("$var", `String "original") ] ] );
                          ("total", `Int 1);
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
              as_ = "mark";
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
                                  `Assoc [ ("$var", `String "original") ] );
                                ("resource", `Null);
                                ("resolvedResource", `Null);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "mark";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ("value", `Assoc [ ("$var", `String "original") ]);
                  ];
            };
          Steps.stream_comes;
          Steps.carries [ "r1" ];
          Steps.asks_for_annotation "told";
          Steps.annotation_is ~correlation:"told" (Steps.variable "original");
          Steps.at_rest;
          Backend
            {
              backend = Hold;
              with_ =
                Some [ ("wire", `String "GET /resources/{id}/annotations") ];
              turned_away = None;
            };
          Observe
            {
              observe =
                {
                  query = "annotations";
                  resource = Some (`Assoc [ ("$var", `String "r1") ]);
                  annotation = None;
                  conversation = None;
                  run = None;
                  search = None;
                  filters = None;
                };
              as_ = "marks";
            };
          Holds
            {
              holds = "marks";
              state = `Assoc [ ("status", `String "pending") ];
            };
          Scopes { scopes = [ `Assoc [ ("$var", `String "r1") ] ] };
          Backend
            {
              backend = Annotations;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ( "annotations",
                      `Assoc
                        [
                          ( "annotations",
                            `List
                              [
                                `Assoc [ ("$var", `String "original") ];
                                `Assoc [ ("$var", `String "added") ];
                              ] );
                          ("total", `Int 2);
                        ] );
                  ];
              turned_away = None;
            };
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
                          ("annotation", `Assoc [ ("$var", `String "updated") ]);
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "mark";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ("value", `Assoc [ ("$var", `String "updated") ]);
                  ];
            };
          Backend { backend = Release; with_ = None; turned_away = None };
          Http_fetch
            {
              fetch = "GET /resources/{id}/annotations";
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r1") ]) ]);
              status = None;
            };
          Reaches
            {
              reaches = "marks";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ( "value",
                      `List
                        [
                          `Assoc [ ("$var", `String "updated") ];
                          `Assoc [ ("$var", `String "added") ];
                        ] );
                  ];
            };
          Quiet { quiet = 300 };
          Holds
            {
              holds = "marks";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ( "value",
                      `List
                        [
                          `Assoc [ ("$var", `String "updated") ];
                          `Assoc [ ("$var", `String "added") ];
                        ] );
                  ];
            };
        ];
    }
