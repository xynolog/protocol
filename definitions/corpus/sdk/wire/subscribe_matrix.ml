open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "subscribe-matrix"
    {
      about =
        "the stream names the client's global channels and one entry per \
         resource it holds; a resource joins when its first holder takes it \
         and leaves when its last lets go; a changed subscription is handed to \
         a new stream, and the connection stays open throughout";
      source =
        "contract/TRANSPORT-CONTRACT.md § Scopes; contract/TRANSPORT-HTTP.md § \
         Reconnect discipline; BusSubscribeRequest";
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
                    ( "channels",
                      `List
                        [
                          `String "beckon:focus";
                          `String "browse:resource-failed";
                          `String "browse:resource-result";
                        ] );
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
              at = None;
              status = Some 200;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                       ( "global",
                         `List
                           [
                             `String "beckon:focus";
                             `String "browse:resource-failed";
                             `String "browse:resource-result";
                           ] );
                       ("scoped", `List []);
                       ("pendingReplies", `List []);
                     ]);
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          State { state = Open };
          Driver
            {
              driver = "subscribe-resource";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /bus/subscribe";
              at = None;
              status = Some 200;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                       ( "global",
                         `List
                           [
                             `String "beckon:focus";
                             `String "browse:resource-failed";
                             `String "browse:resource-result";
                           ] );
                       ( "scoped",
                         `List
                           [
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r1") ]);
                                 ( "channels",
                                   `Assoc
                                     [
                                       ("$var", `String "resourceScopedChannels");
                                     ] );
                               ];
                           ] );
                       ("pendingReplies", `List []);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "subscribe-resource";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Driver
            {
              driver = "subscribe-resource";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r2") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /bus/subscribe";
              at = None;
              status = Some 200;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                       ( "global",
                         `List
                           [
                             `String "beckon:focus";
                             `String "browse:resource-failed";
                             `String "browse:resource-result";
                           ] );
                       ( "scoped",
                         `List
                           [
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r1") ]);
                                 ( "channels",
                                   `Assoc
                                     [
                                       ("$var", `String "resourceScopedChannels");
                                     ] );
                               ];
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r2") ]);
                                 ( "channels",
                                   `Assoc
                                     [
                                       ("$var", `String "resourceScopedChannels");
                                     ] );
                               ];
                           ] );
                       ("pendingReplies", `List []);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "release-resource";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Driver
            {
              driver = "subscribe-resource";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r3") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /bus/subscribe";
              at = None;
              status = Some 200;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                       ( "global",
                         `List
                           [
                             `String "beckon:focus";
                             `String "browse:resource-failed";
                             `String "browse:resource-result";
                           ] );
                       ( "scoped",
                         `List
                           [
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r1") ]);
                                 ( "channels",
                                   `Assoc
                                     [
                                       ("$var", `String "resourceScopedChannels");
                                     ] );
                               ];
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r2") ]);
                                 ( "channels",
                                   `Assoc
                                     [
                                       ("$var", `String "resourceScopedChannels");
                                     ] );
                               ];
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r3") ]);
                                 ( "channels",
                                   `Assoc
                                     [
                                       ("$var", `String "resourceScopedChannels");
                                     ] );
                               ];
                           ] );
                       ("pendingReplies", `List []);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "release-resource";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /bus/subscribe";
              at = None;
              status = Some 200;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                       ( "global",
                         `List
                           [
                             `String "beckon:focus";
                             `String "browse:resource-failed";
                             `String "browse:resource-result";
                           ] );
                       ( "scoped",
                         `List
                           [
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r2") ]);
                                 ( "channels",
                                   `Assoc
                                     [
                                       ("$var", `String "resourceScopedChannels");
                                     ] );
                               ];
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r3") ]);
                                 ( "channels",
                                   `Assoc
                                     [
                                       ("$var", `String "resourceScopedChannels");
                                     ] );
                               ];
                           ] );
                       ("pendingReplies", `List []);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Stays { stays = Open };
        ];
    }
