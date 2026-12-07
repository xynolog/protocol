open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let emit annotation ~child =
  Driver
    {
      driver = "emit";
      with_ =
        Some
          ([
             ("channel", `String "beckon:sparkle");
             ("payload", `Assoc [ ("annotationId", `String annotation) ]);
             ("continuing", `Assoc [ ("$var", `String "caller") ]);
           ]
          @ if child then [ ("child", `Bool true) ] else []);
      returns = None;
      fails = None;
      as_ = None;
    }

let emitted annotation =
  Wire
    {
      wire = "POST /bus/emit";
      at = None;
      status = Some 202;
      params = None;
      body =
        Some
          (`Assoc
             [
               ("channel", `String "beckon:sparkle");
               ("payload", `Assoc [ ("annotationId", `String annotation) ]);
               ("clientId", `Assoc [ ("$var", `String "clientId") ]);
             ]);
      token = None;
      headers = None;
      answer = None;
      as_ = None;
      follows = None;
      waited = None;
    }

let v =
  Author.case Places.Wire "emit-trace-dropped"
    {
      about =
        "a client whose tracer's sampler drops every span sends an emit made \
         in a span it dropped, and one made in that span's child, in the \
         span's trace, unsampled";
      source = "contract/EVENT-BUS.md § Trace context on a relayed frame";
      planes = Some [ In_process ];
      tier = None;
      telemetry = Some Dropped;
      steps =
        [
          Let
            {
              let_ =
                [
                  ( "caller",
                    `String
                      "00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01"
                  );
                ];
            };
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
              at = None;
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
          emit "a-1" ~child:false;
          emitted "a-1";
          emit "a-2" ~child:true;
          emitted "a-2";
        ];
    }
