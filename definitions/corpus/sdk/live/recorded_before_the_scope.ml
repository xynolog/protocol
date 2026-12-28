open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]

let named name =
  `Assoc
    [
      ("@context", `String "https://schema.org/");
      ("@id", `String "one");
      ("name", `String name);
      ("representations", `List []);
    ]

let backend ?with_ directive =
  Backend { backend = directive; with_; turned_away = None }

let asked as_ =
  Bus_fetch
    {
      fetch = "browse:resource-requested";
      payload = Some (`Assoc [ ("resourceId", var "r1") ]);
      as_;
    }

let answered as_ resource last_sequence =
  backend Emit
    ~with_:
      [
        ("channel", `String "browse:resource-result");
        ("correlationId", var as_);
        ( "payload",
          `Assoc
            [
              ( "response",
                `Assoc
                  [
                    ("resource", var resource);
                    ("lastSequence", `Int last_sequence);
                  ] );
            ] );
      ]

let recorded ?(live = false) channel sequence =
  backend Record
    ~with_:
      ([
         ("resource", var "r1");
         ("channel", `String channel);
         ("sequence", `Int sequence);
       ]
      @ if live then [ ("live", `Bool true) ] else [])

let shows resource =
  Reaches
    {
      reaches = "a";
      state = `Assoc [ ("status", `String "ready"); ("value", var resource) ];
    }

let v =
  Author.case Places.Live "recorded-before-the-scope"
    {
      about =
        "an event recorded after a resource's first answer and before any \
         stream carries the resource's scope reaches the client all the same: \
         it asks again, and shows what the event changed";
      source =
        "contract/CACHE-SEMANTICS.md § B13; contract/TRANSPORT-HTTP.md § \
         Reconnect discipline";
      planes = None;
      tier = Some Fleet;
      telemetry = None;
      steps =
        [
          Let { let_ = [ ("before", named "one"); ("after", named "two") ] };
          backend Listen
            ~with_:
              [ ("channels", `List [ `String "browse:resource-requested" ]) ];
          recorded "yield:created" 1;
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
          backend Hold ~with_:[ ("wire", `String "POST /bus/subscribe") ];
          Observe
            {
              observe =
                {
                  query = "resource";
                  resource = Some (var "r1");
                  annotation = None;
                  conversation = None;
                  run = None;
                  search = None;
                  filters = None;
                };
              as_ = "a";
            };
          asked "f1";
          answered "f1" "before" 1;
          shows "before";
          recorded "yield:representation-added" 2 ~live:true;
          backend Release;
          Scopes { scopes = [ var "r1" ] };
          asked "f2";
          answered "f2" "after" 2;
          shows "after";
        ];
    }
