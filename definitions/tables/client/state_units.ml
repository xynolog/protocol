open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_state_units

let v =
  Author.table "client" "state-units" ~stamp
    {
      comment =
        "What a client's state units do: each case builds units over a \
         scripted transport, drives them, and states what they hold and what \
         they said. Every SDK runs these cases against its own units, so a \
         unit means one thing in every SDK; \
         definitions/tables/client/surface.ml's `stateUnits` names the units \
         and their members, and this table holds what they do. A case names \
         its `unit` (a row of `stateUnits`) and what it is (`case`); an SDK \
         that lacks the unit, as its own repository records, does not run its \
         cases. `transport` is what answers the client's requests: `answers` \
         is `refuses` (every request is refused at once), `never` (every \
         request reaches the gateway and is answered only by an `answer` step) \
         or `jobs` (`job:create` is answered `{\"jobId\": \"job-1\"}`, \
         `job:status-requested` with job-1 running, and anything else is \
         refused at once); `replies` queues responses by operation, each given \
         before the rule; `delayMs` holds every reply that long. The client's \
         stream carries the replies and the broadcasts, never the requests it \
         sent. `made` names each unit the case builds, with what it is built \
         from: a gather, mark or beckon unit its `resourceId`, a yield unit \
         its `locale`, a hover dwell its `delayMs`, saying what is hovered \
         through the client's `beckon.hover`, and a search pipeline its \
         `debounceMs` and `initialQuery`, each the pipeline's own when the \
         case states none, searching with the case's search, which records \
         each query it is asked and gives its answers when a step says. The \
         session's signals are made from nothing. `listen` names channels of \
         the client's bus read from the moment the units are made. `steps` run \
         in order. Driving: `say` publishes on the client's own bus, as a \
         signal or a job event is; `deliver` gives the client a frame from the \
         wire, as another participant's is; `answer` replies to the `nth` \
         request sent on a channel, on `reply`, under that request's \
         correlation id; `queueReply` queues the next response to an \
         operation; `invoke` calls a method of the unit `of` names, with \
         `args` by the method's parameter names; `\"settle\"` lets what is \
         ready run, and what that makes ready, until nothing more is, and \
         moves no time; `pass` settles, then moves the clock, letting what \
         falls due run to its end as it does; `dispose` disposes the named \
         unit; `answerSearch` gives the `nth` query the case's search was \
         asked an answer: its `results`, or null for one still on its way (a \
         query that was abandoned has nobody to give it to). Checking: \
         `expect` states, for each named unit, what members hold now (it lets \
         nothing run first); `sent` lists every request sent on a channel so \
         far, or gives their `count`; `nothingSent` says no request was sent; \
         `heard` lists exactly what the `listen` channels carried since the \
         units were made or since the last `heard`, once what is ready has \
         run; `ended` names members whose readers have ended; `busDestroyed` \
         says whether the client's bus has ended; `searched` lists every query \
         the case's search has been asked so far. A duration is milliseconds, \
         or `{\"timing\": <a name of definitions/tables/client/timing.ml>}` \
         with `times` and `plusMs` to scale and move it. Values are as the \
         wire writes them, compared exactly: a state holding a wire model is \
         written as the wire writes it, ids are strings, none is null, and a \
         search pipeline's state is `{\"results\": […], \"isSearching\": …}`. \
         Two forms compare less: `{\"$has\": {…}}` matches an object holding \
         at least those members, and a state holding an error is written \
         `{\"code\": …}`, `{\"message\": …}` or both, and compared on those; a \
         case states a message only where the wire wrote it, never one an SDK \
         or its test double writes. `{\"$fixture\": name}` is the table's \
         fixture of that name. A `heard` entry gives the frame's `channel`, \
         its `payload` and its `correlationId`, which is absent when the frame \
         carries none, or `{\"sent\": <channel>, \"nth\": <n>}` for the id a \
         request carried. What a case cannot state stays a test of the SDK's \
         own: the axioms, which each SDK's harness checks, and how often a \
         state wakes its readers, which differs by language. The notices the \
         session's signals raise are client types: \
         definitions/schemas/client/types/session_ended.ml, \
         definitions/schemas/client/types/permission_denied.ml and \
         definitions/schemas/client/types/kb_identity_conflict.ml. \
         definitions/tables/client/surface.ml's `sessionNotices` module says \
         where each SDK declares them. The compiler holds each `expect` to \
         definitions/tables/client/surface.ml: each value a unit's member \
         holds is what the member's `gives` says, and null only where the \
         member may hold nothing. Nothing holds this table yet to the bus \
         registry or the timing table: that each channel a case names is the \
         bus registry's and that each `timing` is a name of the timing table, \
         no check reads.";
      fixtures =
        {
          context =
            `Assoc
              [
                ( "focus",
                  `Assoc
                    [
                      ("kind", `String "resource");
                      ( "resource",
                        `Assoc
                          [
                            ("@context", `String "https://schema.org");
                            ("@id", `String "res-1");
                            ("name", `String "A resource");
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/plain");
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ] );
                    ] );
                ("graph", `Assoc [ ("nodes", `List []); ("edges", `List []) ]);
                ("metadata", `Assoc []);
              ];
          generation =
            `Assoc
              [
                ("title", `String "A title");
                ("storageUri", `String "file://generated.md");
                ("context", `Assoc [ ("$fixture", `String "context") ]);
              ];
        };
      cases =
        [
          {
            unit = "match";
            case =
              "runs the search it is asked for, and answers under the asker's \
               id after the wire's reply";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "match:search-results" ];
            steps =
              [
                String;
                Nothing_sent;
                Say
                  {
                    say = "match:search-requested";
                    correlation_id = Some "asked-1";
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("referenceId", `String "ref-1");
                          ("context", `Assoc [ ("$fixture", `String "context") ]);
                        ];
                  };
                String;
                Sent_payloads
                  {
                    sent = "match:search-requested";
                    payloads =
                      [
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ("referenceId", `String "ref-1");
                                  ("resourceId", `String "res-1");
                                ] );
                          ];
                      ];
                  };
                Answer
                  {
                    answer = "match:search-requested";
                    nth = 0;
                    reply = "match:search-results";
                    payload =
                      `Assoc
                        [
                          ("referenceId", `String "ref-1");
                          ("response", `List []);
                        ];
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "match:search-results";
                          correlation_id =
                            Some
                              (Object
                                 { sent = "match:search-requested"; nth = 0 });
                          payload =
                            `Assoc
                              [
                                ("referenceId", `String "ref-1");
                                ("response", `List []);
                              ];
                        };
                        {
                          channel = "match:search-results";
                          correlation_id = Some (String "asked-1");
                          payload =
                            `Assoc
                              [
                                ("referenceId", `String "ref-1");
                                ("response", `List []);
                              ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "match";
            case =
              "says a search that failed, with its reference and the reason, \
               under the asker's id";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "match:search-failed" ];
            steps =
              [
                Say
                  {
                    say = "match:search-requested";
                    correlation_id = Some "asked-1";
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("referenceId", `String "ref-1");
                          ("context", `Assoc [ ("$fixture", `String "context") ]);
                        ];
                  };
                String;
                Answer
                  {
                    answer = "match:search-requested";
                    nth = 0;
                    reply = "match:search-failed";
                    payload =
                      `Assoc
                        [
                          ("referenceId", `String "ref-1");
                          ("message", `String "the index is down");
                        ];
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "match:search-failed";
                          correlation_id =
                            Some
                              (Object
                                 { sent = "match:search-requested"; nth = 0 });
                          payload =
                            `Assoc
                              [
                                ("referenceId", `String "ref-1");
                                ("message", `String "the index is down");
                              ];
                        };
                        {
                          channel = "match:search-failed";
                          correlation_id = Some (String "asked-1");
                          payload =
                            `Assoc
                              [
                                ("referenceId", `String "ref-1");
                                ("message", `String "the index is down");
                              ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "match";
            case =
              "says a search never answered as failed, at the request's \
               deadline";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "match:search-failed" ];
            steps =
              [
                Say
                  {
                    say = "match:search-requested";
                    correlation_id = Some "asked-1";
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("referenceId", `String "ref-1");
                          ("context", `Assoc [ ("$fixture", `String "context") ]);
                        ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "busRequestTimeoutMs";
                          times = None;
                          plus_ms = Some (-1000);
                        };
                  };
                Heard { heard = [] };
                Pass { pass = Integer 2000 };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "match:search-failed";
                          correlation_id = Some (String "asked-1");
                          payload =
                            `Assoc
                              [
                                ( "$has",
                                  `Assoc [ ("referenceId", `String "ref-1") ] );
                              ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "match";
            case = "disposed, runs nothing, and leaves the client's bus alone";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Dispose { dispose = "unit" };
                Say
                  {
                    say = "match:search-requested";
                    correlation_id = Some "asked-1";
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("referenceId", `String "ref-1");
                          ("context", `Assoc [ ("$fixture", `String "context") ]);
                        ];
                  };
                String;
                Nothing_sent;
                Bus_destroyed { bus_destroyed = false };
              ];
          };
          {
            unit = "beckon";
            case = "holds what is hovered, and a hover of none clears it";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Expect
                  { expect = [ ("unit", [ ("hoveredAnnotationId", `Null) ]) ] };
                Say
                  {
                    say = "beckon:hover";
                    correlation_id = None;
                    payload = `Assoc [ ("annotationId", `String "ann-1") ];
                  };
                String;
                Expect
                  {
                    expect =
                      [ ("unit", [ ("hoveredAnnotationId", `String "ann-1") ]) ];
                  };
                Say
                  {
                    say = "beckon:hover";
                    correlation_id = None;
                    payload = `Assoc [ ("annotationId", `Null) ];
                  };
                String;
                Expect
                  { expect = [ ("unit", [ ("hoveredAnnotationId", `Null) ]) ] };
              ];
          };
          {
            unit = "beckon";
            case = "sparkles what is hovered, and nothing when nothing is";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "beckon:sparkle" ];
            steps =
              [
                Say
                  {
                    say = "beckon:hover";
                    correlation_id = None;
                    payload = `Assoc [ ("annotationId", `String "ann-1") ];
                  };
                Say
                  {
                    say = "beckon:hover";
                    correlation_id = None;
                    payload = `Assoc [ ("annotationId", `Null) ];
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "beckon:sparkle";
                          correlation_id = None;
                          payload = `Assoc [ ("annotationId", `String "ann-1") ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "beckon";
            case =
              "turns the focus to an annotation that is opened, here or by \
               another participant";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "beckon:focus" ];
            steps =
              [
                Say
                  {
                    say = "browse:click";
                    correlation_id = None;
                    payload = `Assoc [ ("annotationId", `String "ann-1") ];
                  };
                Deliver
                  {
                    deliver = "browse:click";
                    correlation_id = None;
                    payload = `Assoc [ ("annotationId", `String "ann-2") ];
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "beckon:focus";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("annotationId", `String "ann-1");
                              ];
                        };
                        {
                          channel = "beckon:focus";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("annotationId", `String "ann-2");
                              ];
                        };
                      ];
                  };
                Expect
                  { expect = [ ("unit", [ ("hoveredAnnotationId", `Null) ]) ] };
              ];
          };
          {
            unit = "beckon";
            case = "focus says the focus";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "beckon:focus" ];
            steps =
              [
                Invoke
                  {
                    invoke = "focus";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-7") ];
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "beckon:focus";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("annotationId", `String "ann-7");
                              ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "beckon";
            case =
              "disposed, hears nothing and says nothing, and leaves the \
               client's bus alone";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "beckon:sparkle"; "beckon:focus" ];
            steps =
              [
                Dispose { dispose = "unit" };
                Say
                  {
                    say = "beckon:hover";
                    correlation_id = None;
                    payload = `Assoc [ ("annotationId", `String "ann-1") ];
                  };
                Say
                  {
                    say = "browse:click";
                    correlation_id = None;
                    payload = `Assoc [ ("annotationId", `String "ann-1") ];
                  };
                Invoke
                  {
                    invoke = "focus";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Heard { heard = [] };
                Ended { ended = [ ("unit", [ "hoveredAnnotationId" ]) ] };
                Expect
                  { expect = [ ("unit", [ ("hoveredAnnotationId", `Null) ]) ] };
                Bus_destroyed { bus_destroyed = false };
              ];
          };
          {
            unit = "hoverDwell";
            case =
              "a pointer that rests hovers, and one that leaves stops at once";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms =
                      Some
                        (Object
                           {
                             timing = "hoverDelayMs";
                             times = None;
                             plus_ms = None;
                           });
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "beckon:hover" ];
            steps =
              [
                Invoke
                  {
                    invoke = "enter";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "hoverDelayMs";
                          times = None;
                          plus_ms = Some (-2);
                        };
                  };
                Heard { heard = [] };
                Pass { pass = Integer 4 };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "beckon:hover";
                          correlation_id = None;
                          payload = `Assoc [ ("annotationId", `String "ann-1") ];
                        };
                      ];
                  };
                Invoke { invoke = "leave"; of_ = "unit"; args = [] };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "beckon:hover";
                          correlation_id = None;
                          payload = `Assoc [ ("annotationId", `Null) ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "hoverDwell";
            case = "a pointer that passes over hovers nothing";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms =
                      Some
                        (Object
                           {
                             timing = "hoverDelayMs";
                             times = None;
                             plus_ms = None;
                           });
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "beckon:hover" ];
            steps =
              [
                Invoke
                  {
                    invoke = "enter";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "hoverDelayMs";
                          times = Some 0.5;
                          plus_ms = None;
                        };
                  };
                Invoke { invoke = "leave"; of_ = "unit"; args = [] };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "hoverDelayMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Heard { heard = [] };
              ];
          };
          {
            unit = "hoverDwell";
            case = "a pointer that moves on hovers only where it rests";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms =
                      Some
                        (Object
                           {
                             timing = "hoverDelayMs";
                             times = None;
                             plus_ms = None;
                           });
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "beckon:hover" ];
            steps =
              [
                Invoke
                  {
                    invoke = "enter";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "hoverDelayMs";
                          times = Some 0.5;
                          plus_ms = None;
                        };
                  };
                Invoke
                  {
                    invoke = "enter";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-2") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "hoverDelayMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "beckon:hover";
                          correlation_id = None;
                          payload = `Assoc [ ("annotationId", `String "ann-2") ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "hoverDwell";
            case = "an annotation already hovered is not said again";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms =
                      Some
                        (Object
                           {
                             timing = "hoverDelayMs";
                             times = None;
                             plus_ms = None;
                           });
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "beckon:hover" ];
            steps =
              [
                Invoke
                  {
                    invoke = "enter";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "hoverDelayMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Invoke
                  {
                    invoke = "enter";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "hoverDelayMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "beckon:hover";
                          correlation_id = None;
                          payload = `Assoc [ ("annotationId", `String "ann-1") ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "hoverDwell";
            case = "disposed, forgets the rest it was waiting out";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms =
                      Some
                        (Object
                           {
                             timing = "hoverDelayMs";
                             times = None;
                             plus_ms = None;
                           });
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "beckon:hover" ];
            steps =
              [
                Invoke
                  {
                    invoke = "enter";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Dispose { dispose = "unit" };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "hoverDelayMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Heard { heard = [] };
              ];
          };
          {
            unit = "hoverDwell";
            case =
              "disposed, says nothing more, not even the pointer leaving what \
               it hovered";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms =
                      Some
                        (Object
                           {
                             timing = "hoverDelayMs";
                             times = None;
                             plus_ms = None;
                           });
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "beckon:hover" ];
            steps =
              [
                Invoke
                  {
                    invoke = "enter";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "hoverDelayMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Invoke
                  {
                    invoke = "enter";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-2") ];
                  };
                Dispose { dispose = "unit" };
                Invoke { invoke = "leave"; of_ = "unit"; args = [] };
                Invoke
                  {
                    invoke = "enter";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-3") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "hoverDelayMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "beckon:hover";
                          correlation_id = None;
                          payload = `Assoc [ ("annotationId", `String "ann-1") ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "gather";
            case = "begins with nothing, and asks for nothing";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("context", `Null);
                            ("loading", `Bool false);
                            ("error", `Null);
                            ("annotationId", `Null);
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool false);
                            ("resourceError", `Null);
                          ] );
                      ];
                  };
                Nothing_sent;
              ];
          };
          {
            unit = "gather";
            case =
              "asks for an annotation's context of its own resource, and holds \
               it";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "gatherAnnotation";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("context", `Null);
                            ("loading", `Bool true);
                            ("error", `Null);
                            ("annotationId", `String "ann-1");
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool false);
                            ("resourceError", `Null);
                          ] );
                      ];
                  };
                Sent_payloads
                  {
                    sent = "gather:requested";
                    payloads =
                      [
                        `Assoc
                          [
                            ("annotationId", `String "ann-1");
                            ("resourceId", `String "res-1");
                          ];
                      ];
                  };
                Answer
                  {
                    answer = "gather:requested";
                    nth = 0;
                    reply = "gather:complete";
                    payload =
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "response",
                            `Assoc [ ("$fixture", `String "context") ] );
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "context",
                              `Assoc [ ("$fixture", `String "context") ] );
                            ("loading", `Bool false);
                            ("error", `Null);
                            ("annotationId", `String "ann-1");
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool false);
                            ("resourceError", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "gather";
            case = "takes the window it is asked for";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "gatherAnnotation";
                    of_ = "unit";
                    args =
                      [
                        ("annotationId", `String "ann-1");
                        ("options", `Assoc [ ("contextWindow", `Int 500) ]);
                      ];
                  };
                String;
                Sent_payloads
                  {
                    sent = "gather:requested";
                    payloads =
                      [
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ( "options",
                                    `Assoc [ ("contextWindow", `Int 500) ] );
                                ] );
                          ];
                      ];
                  };
              ];
          };
          {
            unit = "gather";
            case =
              "takes the contexts it is asked for, a context left out as well \
               as one asked for";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "gatherAnnotation";
                    of_ = "unit";
                    args =
                      [
                        ("annotationId", `String "ann-1");
                        ( "options",
                          `Assoc
                            [
                              ("includeSourceContext", `Bool false);
                              ("includeTargetContext", `Bool true);
                            ] );
                      ];
                  };
                String;
                Sent_payloads
                  {
                    sent = "gather:requested";
                    payloads =
                      [
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ( "options",
                                    `Assoc
                                      [
                                        ("includeSourceContext", `Bool false);
                                        ("includeTargetContext", `Bool true);
                                      ] );
                                ] );
                          ];
                      ];
                  };
              ];
          };
          {
            unit = "gather";
            case =
              "holds the failure of a gather, and the next one clears it and \
               the context the last one left";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "gatherAnnotation";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                String;
                Answer
                  {
                    answer = "gather:requested";
                    nth = 0;
                    reply = "gather:failed";
                    payload =
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ("message", `String "no such annotation");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("context", `Null);
                            ("loading", `Bool false);
                            ( "error",
                              `Assoc
                                [ ("message", `String "no such annotation") ] );
                            ("annotationId", `String "ann-1");
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool false);
                            ("resourceError", `Null);
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "gatherAnnotation";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-2") ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("context", `Null);
                            ("loading", `Bool true);
                            ("error", `Null);
                            ("annotationId", `String "ann-2");
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool false);
                            ("resourceError", `Null);
                          ] );
                      ];
                  };
                Answer
                  {
                    answer = "gather:requested";
                    nth = 1;
                    reply = "gather:complete";
                    payload =
                      `Assoc
                        [
                          ("annotationId", `String "ann-2");
                          ( "response",
                            `Assoc [ ("$fixture", `String "context") ] );
                        ];
                  };
                String;
                Invoke
                  {
                    invoke = "gatherAnnotation";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-3") ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("context", `Null);
                            ("loading", `Bool true);
                            ("error", `Null);
                            ("annotationId", `String "ann-3");
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool false);
                            ("resourceError", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "gather";
            case = "fails a gather never answered, at the request's deadline";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "gatherAnnotation";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "busRequestTimeoutMs";
                          times = None;
                          plus_ms = Some (-1000);
                        };
                  };
                Expect { expect = [ ("unit", [ ("loading", `Bool true) ]) ] };
                Pass { pass = Integer 2000 };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("loading", `Bool false);
                            ("error", `Assoc [ ("code", `String "bus.timeout") ]);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "gather";
            case =
              "a resource's gather is loading when the call returns, and then \
               holds the context";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "gatherResource";
                    of_ = "unit";
                    args = [ ("resourceId", `String "res-9") ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("context", `Null);
                            ("loading", `Bool false);
                            ("error", `Null);
                            ("annotationId", `Null);
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool true);
                            ("resourceError", `Null);
                          ] );
                      ];
                  };
                String;
                Sent_payloads
                  {
                    sent = "gather:resource-requested";
                    payloads =
                      [
                        `Assoc
                          [
                            ("$has", `Assoc [ ("resourceId", `String "res-9") ]);
                          ];
                      ];
                  };
                Answer
                  {
                    answer = "gather:resource-requested";
                    nth = 0;
                    reply = "gather:resource-complete";
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-9");
                          ( "response",
                            `Assoc [ ("$fixture", `String "context") ] );
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("context", `Null);
                            ("loading", `Bool false);
                            ("error", `Null);
                            ("annotationId", `Null);
                            ( "resourceContext",
                              `Assoc [ ("$fixture", `String "context") ] );
                            ("resourceLoading", `Bool false);
                            ("resourceError", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "gather";
            case =
              "a resource's gather holds its failure, and the next one clears \
               it";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "gatherResource";
                    of_ = "unit";
                    args = [ ("resourceId", `String "res-9") ];
                  };
                String;
                Answer
                  {
                    answer = "gather:resource-requested";
                    nth = 0;
                    reply = "gather:resource-failed";
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-9");
                          ("message", `String "no such resource");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("context", `Null);
                            ("loading", `Bool false);
                            ("error", `Null);
                            ("annotationId", `Null);
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool false);
                            ( "resourceError",
                              `Assoc [ ("message", `String "no such resource") ]
                            );
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "gatherResource";
                    of_ = "unit";
                    args = [ ("resourceId", `String "res-9") ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("context", `Null);
                            ("loading", `Bool false);
                            ("error", `Null);
                            ("annotationId", `Null);
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool true);
                            ("resourceError", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "gather";
            case = "keeps an annotation's gather and a resource's apart";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "gatherAnnotation";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Invoke
                  {
                    invoke = "gatherResource";
                    of_ = "unit";
                    args = [ ("resourceId", `String "res-9") ];
                  };
                String;
                Answer
                  {
                    answer = "gather:resource-requested";
                    nth = 0;
                    reply = "gather:resource-failed";
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-9");
                          ("message", `String "no such resource");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("context", `Null);
                            ("loading", `Bool true);
                            ("error", `Null);
                            ("annotationId", `String "ann-1");
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool false);
                            ( "resourceError",
                              `Assoc [ ("message", `String "no such resource") ]
                            );
                          ] );
                      ];
                  };
                Answer
                  {
                    answer = "gather:requested";
                    nth = 0;
                    reply = "gather:complete";
                    payload =
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "response",
                            `Assoc [ ("$fixture", `String "context") ] );
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "context",
                              `Assoc [ ("$fixture", `String "context") ] );
                            ("loading", `Bool false);
                            ("error", `Null);
                            ("annotationId", `String "ann-1");
                            ("resourceContext", `Null);
                            ("resourceLoading", `Bool false);
                            ( "resourceError",
                              `Assoc [ ("message", `String "no such resource") ]
                            );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "gather";
            case =
              "disposed, is inert, an answer that comes later lands nowhere, \
               and it leaves the client's bus alone";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "gatherAnnotation";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-1") ];
                  };
                Invoke
                  {
                    invoke = "gatherResource";
                    of_ = "unit";
                    args = [ ("resourceId", `String "res-9") ];
                  };
                String;
                Dispose { dispose = "unit" };
                Answer
                  {
                    answer = "gather:requested";
                    nth = 0;
                    reply = "gather:complete";
                    payload =
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "response",
                            `Assoc [ ("$fixture", `String "context") ] );
                        ];
                  };
                Answer
                  {
                    answer = "gather:resource-requested";
                    nth = 0;
                    reply = "gather:resource-complete";
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-9");
                          ( "response",
                            `Assoc [ ("$fixture", `String "context") ] );
                        ];
                  };
                Invoke
                  {
                    invoke = "gatherAnnotation";
                    of_ = "unit";
                    args = [ ("annotationId", `String "ann-2") ];
                  };
                Invoke
                  {
                    invoke = "gatherResource";
                    of_ = "unit";
                    args = [ ("resourceId", `String "res-9") ];
                  };
                String;
                Ended { ended = [ ("unit", [ "context"; "resourceContext" ]) ] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [ ("context", `Null); ("resourceContext", `Null) ] );
                      ];
                  };
                Sent_count { sent = "gather:requested"; count = 1 };
                Sent_count { sent = "gather:resource-requested"; count = 1 };
                Bus_destroyed { bus_destroyed = false };
              ];
          };
          {
            unit = "search";
            case =
              "begins idle, and a query of nothing but spaces searches for \
               nothing";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("query", `String "");
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List []);
                                  ("isSearching", `Bool false);
                                ] );
                          ] );
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "   ") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Searched { searched = [] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List []);
                                  ("isSearching", `Bool false);
                                ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "search";
            case =
              "waits for the query to stay the same, and holds the query as it \
               is typed";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "p") ];
                  };
                Expect { expect = [ ("unit", [ ("query", `String "p") ]) ] };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = Some 0.5;
                          plus_ms = None;
                        };
                  };
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "pa") ];
                  };
                Expect { expect = [ ("unit", [ ("query", `String "pa") ]) ] };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = Some 0.5;
                          plus_ms = None;
                        };
                  };
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "par") ];
                  };
                Expect { expect = [ ("unit", [ ("query", `String "par") ]) ] };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = Some 0.5;
                          plus_ms = None;
                        };
                  };
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "pari") ];
                  };
                Expect { expect = [ ("unit", [ ("query", `String "pari") ]) ] };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = Some 0.5;
                          plus_ms = None;
                        };
                  };
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "paris") ];
                  };
                Expect { expect = [ ("unit", [ ("query", `String "paris") ]) ] };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = Some 0.5;
                          plus_ms = None;
                        };
                  };
                Searched { searched = [] };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Searched { searched = [ "paris" ] };
              ];
          };
          {
            unit = "search";
            case = "waits as long as it was told";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = Some 2000;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "paris") ];
                  };
                Pass { pass = Integer 1900 };
                Searched { searched = [] };
                Pass { pass = Integer 200 };
                Searched { searched = [ "paris" ] };
              ];
          };
          {
            unit = "search";
            case =
              "begun with a query, searches for it without the spaces around \
               it once it has settled";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = Some " paris ";
                  } );
              ];
            listen = None;
            steps =
              [
                Expect
                  { expect = [ ("unit", [ ("query", `String " paris ") ]) ] };
                Searched { searched = [] };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Searched { searched = [ "paris" ] };
              ];
          };
          {
            unit = "search";
            case =
              "is searching until its results are known, and follows them after";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = Some "paris";
                  } );
              ];
            listen = None;
            steps =
              [
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List []);
                                  ("isSearching", `Bool true);
                                ] );
                          ] );
                      ];
                  };
                Answer_search { answer_search = 0; results = None };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List []);
                                  ("isSearching", `Bool true);
                                ] );
                          ] );
                      ];
                  };
                Answer_search
                  {
                    answer_search = 0;
                    results = Some [ "Paris"; "Paris, Texas" ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ( "results",
                                    `List
                                      [
                                        `String "Paris"; `String "Paris, Texas";
                                      ] );
                                  ("isSearching", `Bool false);
                                ] );
                          ] );
                      ];
                  };
                Answer_search { answer_search = 0; results = Some [ "Paris" ] };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List [ `String "Paris" ]);
                                  ("isSearching", `Bool false);
                                ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "search";
            case = "a new query abandons the search before it";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = Some "paris";
                  } );
              ];
            listen = None;
            steps =
              [
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "rome") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Searched { searched = [ "paris"; "rome" ] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List []);
                                  ("isSearching", `Bool true);
                                ] );
                          ] );
                      ];
                  };
                Answer_search { answer_search = 0; results = Some [ "Paris" ] };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List []);
                                  ("isSearching", `Bool true);
                                ] );
                          ] );
                      ];
                  };
                Answer_search { answer_search = 1; results = Some [ "Rome" ] };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List [ `String "Rome" ]);
                                  ("isSearching", `Bool false);
                                ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "search";
            case = "a query already searched for is not searched for again";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = Some "paris";
                  } );
              ];
            listen = None;
            steps =
              [
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Answer_search { answer_search = 0; results = Some [ "Paris" ] };
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "pari") ];
                  };
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "paris") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Searched { searched = [ "paris" ] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List [ `String "Paris" ]);
                                  ("isSearching", `Bool false);
                                ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "search";
            case =
              "a query that is cleared has no results, and abandons its search";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = Some "paris";
                  } );
              ];
            listen = None;
            steps =
              [
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Answer_search { answer_search = 0; results = Some [ "Paris" ] };
                String;
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List []);
                                  ("isSearching", `Bool false);
                                ] );
                          ] );
                      ];
                  };
                Answer_search
                  {
                    answer_search = 0;
                    results = Some [ "Paris"; "Paris, Texas" ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "state",
                              `Assoc
                                [
                                  ("results", `List []);
                                  ("isSearching", `Bool false);
                                ] );
                          ] );
                      ];
                  };
                Searched { searched = [ "paris" ] };
              ];
          };
          {
            unit = "search";
            case = "disposed, is inert";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = Some "paris";
                  } );
              ];
            listen = None;
            steps =
              [
                Dispose { dispose = "unit" };
                Invoke
                  {
                    invoke = "setQuery";
                    of_ = "unit";
                    args = [ ("value", `String "rome") ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "searchDebounceMs";
                          times = None;
                          plus_ms = Some 2;
                        };
                  };
                Ended { ended = [ ("unit", [ "query"; "state" ]) ] };
                Expect { expect = [ ("unit", [ ("query", `String "paris") ]) ] };
                Searched { searched = [] };
              ];
          };
          {
            unit = "yield";
            case =
              "begins idle, and generates in its locale unless a language is \
               stated";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "fr";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Null);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc
                            [
                              ("title", `String "A title");
                              ("storageUri", `String "file://generated.md");
                              ( "context",
                                `Assoc [ ("$fixture", `String "context") ] );
                              ("language", `String "de");
                              ("maxTokens", `Int 900);
                            ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc
                            [
                              ("title", `String "A title");
                              ("storageUri", `String "file://generated.md");
                              ( "context",
                                `Assoc [ ("$fixture", `String "context") ] );
                              ("language", `String "");
                            ] );
                      ];
                  };
                String;
                Sent_payloads
                  {
                    sent = "job:create";
                    payloads =
                      [
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ("jobType", `String "yield");
                                  ( "params",
                                    `Assoc
                                      [
                                        ( "$has",
                                          `Assoc [ ("language", `String "fr") ]
                                        );
                                      ] );
                                ] );
                          ];
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ("jobType", `String "yield");
                                  ( "params",
                                    `Assoc
                                      [
                                        ("title", `String "A title");
                                        ( "storageUri",
                                          `String "file://generated.md" );
                                        ( "context",
                                          `Assoc
                                            [ ("$fixture", `String "context") ]
                                        );
                                        ("language", `String "de");
                                        ("maxTokens", `Int 900);
                                      ] );
                                ] );
                          ];
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ("jobType", `String "yield");
                                  ( "params",
                                    `Assoc
                                      [
                                        ( "$has",
                                          `Assoc [ ("language", `String "fr") ]
                                        );
                                      ] );
                                ] );
                          ];
                      ];
                  };
              ];
          };
          {
            unit = "yield";
            case =
              "shows a run's progress, and keeps it with the outcome when the \
               run ends";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Null);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 5);
                          ("progress", `Assoc [ ("percentage", `Int 5) ]);
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool true);
                            ("progress", `Assoc [ ("percentage", `Int 5) ]);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 95);
                          ("progress", `Assoc [ ("percentage", `Int 95) ]);
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool true);
                            ("progress", `Assoc [ ("percentage", `Int 95) ]);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ( "result",
                            `Assoc
                              [
                                ("resourceId", `String "res-new");
                                ("resourceName", `String "New");
                                ("truncated", `Bool true);
                                ("citations", `Int 12);
                                ("citationsDropped", `Int 1);
                              ] );
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Assoc [ ("percentage", `Int 95) ]);
                            ( "outcome",
                              `Assoc
                                [
                                  ("resourceId", `String "res-new");
                                  ("resourceName", `String "New");
                                  ("truncated", `Bool true);
                                  ("citations", `Int 12);
                                  ("citationsDropped", `Int 1);
                                ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "yield";
            case = "holds its job's id from the queue's answer to the job's end";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Expect { expect = [ ("unit", [ ("jobId", `Null) ]) ] };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `Null) ]) ] };
                Answer
                  {
                    answer = "job:create";
                    nth = 0;
                    reply = "job:created";
                    payload =
                      `Assoc
                        [ ("response", `Assoc [ ("jobId", `String "job-1") ]) ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("jobId", `String "job-1");
                            ("isGenerating", `Bool false);
                          ] );
                      ];
                  };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 5);
                          ("progress", `Assoc [ ("percentage", `Int 5) ]);
                        ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `String "job-1") ]) ] };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ( "result",
                            `Assoc
                              [
                                ("resourceId", `String "res-new");
                                ("resourceName", `String "New");
                                ("truncated", `Bool false);
                                ("citations", `Int 0);
                                ("citationsDropped", `Int 0);
                              ] );
                        ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `Null) ]) ] };
              ];
          };
          {
            unit = "yield";
            case =
              "forgets the id of a job that fails, and of the last run when \
               another begins";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `String "job-1") ]) ] };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                Expect { expect = [ ("unit", [ ("jobId", `Null) ]) ] };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `String "job-1") ]) ] };
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("error", `String "the model refused");
                        ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `Null) ]) ] };
              ];
          };
          {
            unit = "yield";
            case = "has no outcome from a completion that carries no generation";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 5);
                          ("progress", `Assoc [ ("percentage", `Int 5) ]);
                        ];
                  };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Assoc [ ("percentage", `Int 5) ]);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "yield";
            case =
              "clears the progress of a run that fails, and holds why it ended";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 5);
                          ("progress", `Assoc [ ("percentage", `Int 5) ]);
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool true);
                            ("progress", `Assoc [ ("percentage", `Int 5) ]);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Expect { expect = [ ("unit", [ ("failure", `Null) ]) ] };
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("error", `String "the model refused");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Null);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "failure",
                              `Assoc
                                [
                                  ("code", `String "job.failed");
                                  ("message", `String "the model refused");
                                ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "yield";
            case =
              "keeps a cancelled run's progress and says it was cancelled, \
               until it is dismissed";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 40);
                          ("progress", `Assoc [ ("percentage", `Int 40) ]);
                        ];
                  };
                String;
                Queue_reply
                  {
                    queue_reply = "job:status-requested";
                    response =
                      `Assoc
                        [
                          ("status", `String "cancelled");
                          ( "metadata",
                            `Assoc
                              [
                                ("id", `String "job-1");
                                ("type", `String "yield");
                                ( "userId",
                                  `String "did:web:example.org:users:alice" );
                                ("created", `String "2026-10-01T00:00:00.000Z");
                                ("retryCount", `Int 0);
                                ("maxRetries", `Int 0);
                              ] );
                          ( "params",
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("title", `String "A generated resource");
                              ] );
                          ("completedAt", `String "2026-10-01T00:00:05.000Z");
                          ( "cancelledBy",
                            `String "did:web:example.org:users:alice" );
                        ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "jobSilenceMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Assoc [ ("percentage", `Int 40) ]);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "failure",
                              `Assoc [ ("code", `String "job.cancelled") ] );
                          ] );
                      ];
                  };
                Invoke { invoke = "dismissProgress"; of_ = "unit"; args = [] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Null);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Expect { expect = [ ("unit", [ ("failure", `Null) ]) ] };
              ];
          };
          {
            unit = "yield";
            case = "begins each run without the last one's progress";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 40);
                          ("progress", `Assoc [ ("percentage", `Int 40) ]);
                        ];
                  };
                String;
                Queue_reply
                  {
                    queue_reply = "job:status-requested";
                    response =
                      `Assoc
                        [
                          ("status", `String "cancelled");
                          ( "metadata",
                            `Assoc
                              [
                                ("id", `String "job-1");
                                ("type", `String "yield");
                                ( "userId",
                                  `String "did:web:example.org:users:alice" );
                                ("created", `String "2026-10-01T00:00:00.000Z");
                                ("retryCount", `Int 0);
                                ("maxRetries", `Int 0);
                              ] );
                          ( "params",
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("title", `String "A generated resource");
                              ] );
                          ("completedAt", `String "2026-10-01T00:00:05.000Z");
                          ( "cancelledBy",
                            `String "did:web:example.org:users:alice" );
                        ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "jobSilenceMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Assoc [ ("percentage", `Int 40) ]);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Null);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "yield";
            case =
              "keeps generating through an attempt that will be tried again";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 5);
                          ("progress", `Assoc [ ("percentage", `Int 5) ]);
                        ];
                  };
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("error", `String "busy");
                          ("willRetry", `Bool true);
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool true);
                            ("progress", `Assoc [ ("percentage", `Int 5) ]);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "yield";
            case =
              "stops generating when a run stalls, and holds that it stalled";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                        ("stallDeadlineMs", `Int 5000);
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 5);
                          ("progress", `Assoc [ ("percentage", `Int 5) ]);
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool true);
                            ("progress", `Assoc [ ("percentage", `Int 5) ]);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Pass { pass = Integer 6000 };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Null);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "failure",
                              `Assoc [ ("code", `String "job.stalled") ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "yield";
            case =
              "holds why a run failed until it is dismissed or another begins, \
               and a retried attempt is no failure";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("error", `String "the model refused");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "failure",
                              `Assoc [ ("code", `String "job.failed") ] );
                          ] );
                      ];
                  };
                Invoke { invoke = "dismissProgress"; of_ = "unit"; args = [] };
                Expect { expect = [ ("unit", [ ("failure", `Null) ]) ] };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("error", `String "the model refused");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "failure",
                              `Assoc [ ("code", `String "job.failed") ] );
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                Expect { expect = [ ("unit", [ ("failure", `Null) ]) ] };
                String;
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("error", `String "busy");
                          ("willRetry", `Bool true);
                        ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("failure", `Null) ]) ] };
              ];
          };
          {
            unit = "yield";
            case = "dismissed, or begun again, clears what the last run left";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 95);
                          ("progress", `Assoc [ ("percentage", `Int 95) ]);
                        ];
                  };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ( "result",
                            `Assoc
                              [
                                ("resourceId", `String "res-new");
                                ("resourceName", `String "New");
                                ("truncated", `Bool false);
                                ("citations", `Int 0);
                                ("citationsDropped", `Int 0);
                              ] );
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Assoc [ ("percentage", `Int 95) ]);
                            ( "outcome",
                              `Assoc
                                [
                                  ("resourceId", `String "res-new");
                                  ("resourceName", `String "New");
                                  ("truncated", `Bool false);
                                  ("citations", `Int 0);
                                  ("citationsDropped", `Int 0);
                                ] );
                          ] );
                      ];
                  };
                Invoke { invoke = "dismissProgress"; of_ = "unit"; args = [] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("isGenerating", `Bool false);
                            ("progress", `Null);
                            ("outcome", `Null);
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 95);
                          ("progress", `Assoc [ ("percentage", `Int 95) ]);
                        ];
                  };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ( "result",
                            `Assoc
                              [
                                ("resourceId", `String "res-new");
                                ("resourceName", `String "New");
                                ("truncated", `Bool false);
                                ("citations", `Int 0);
                                ("citationsDropped", `Int 0);
                              ] );
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "outcome",
                              `Assoc
                                [
                                  ("resourceId", `String "res-new");
                                  ("resourceName", `String "New");
                                  ("truncated", `Bool false);
                                  ("citations", `Int 0);
                                  ("citationsDropped", `Int 0);
                                ] );
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                Expect { expect = [ ("unit", [ ("outcome", `Null) ]) ] };
              ];
          };
          {
            unit = "yield";
            case = "disposed, is inert, and leaves the client's bus alone";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = Some "en";
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                String;
                Dispose { dispose = "unit" };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 5);
                          ("progress", `Assoc [ ("percentage", `Int 5) ]);
                        ];
                  };
                Invoke
                  {
                    invoke = "generate";
                    of_ = "unit";
                    args =
                      [
                        ("params", `Assoc [ ("$fixture", `String "generation") ]);
                      ];
                  };
                Invoke { invoke = "dismissProgress"; of_ = "unit"; args = [] };
                String;
                Ended { ended = [ ("unit", [ "isGenerating"; "progress" ]) ] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [ ("isGenerating", `Bool false); ("progress", `Null) ]
                        );
                      ];
                  };
                Sent_count { sent = "job:create"; count = 1 };
                Bus_destroyed { bus_destroyed = false };
              ];
          };
          {
            unit = "mark";
            case =
              "holds the annotation a selection asks for, until it is cancelled";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("pendingAnnotation", `Null);
                            ("delegatingMotivation", `Null);
                            ("progress", `Null);
                          ] );
                      ];
                  };
                Say
                  {
                    say = "mark:requested";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "hello");
                              ] );
                          ("motivation", `String "highlighting");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "pendingAnnotation",
                              `Assoc
                                [
                                  ( "selector",
                                    `Assoc
                                      [
                                        ("type", `String "TextQuoteSelector");
                                        ("exact", `String "hello");
                                      ] );
                                  ("motivation", `String "highlighting");
                                ] );
                          ] );
                      ];
                  };
                Invoke { invoke = "cancelPending"; of_ = "unit"; args = [] };
                String;
                Expect
                  { expect = [ ("unit", [ ("pendingAnnotation", `Null) ]) ] };
              ];
          };
          {
            unit = "mark";
            case = "carries a selector of several as it was given";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Say
                  {
                    say = "mark:requested";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ( "selector",
                            `List
                              [
                                `Assoc
                                  [
                                    ("type", `String "TextPositionSelector");
                                    ("start", `Int 3);
                                    ("end", `Int 8);
                                  ];
                                `Assoc
                                  [
                                    ("type", `String "TextQuoteSelector");
                                    ("exact", `String "hello");
                                    ("prefix", `String "oh ");
                                    ("suffix", `String " there");
                                  ];
                                `Assoc
                                  [
                                    ("type", `String "SvgSelector");
                                    ("value", `String "<svg/>");
                                  ];
                                `Assoc
                                  [
                                    ("type", `String "FragmentSelector");
                                    ("value", `String "page=2");
                                    ( "conformsTo",
                                      `String
                                        "http://tools.ietf.org/rfc/rfc3778" );
                                  ];
                              ] );
                          ("motivation", `String "linking");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "pendingAnnotation",
                              `Assoc
                                [
                                  ( "selector",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ( "type",
                                              `String "TextPositionSelector" );
                                            ("start", `Int 3);
                                            ("end", `Int 8);
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "TextQuoteSelector");
                                            ("exact", `String "hello");
                                            ("prefix", `String "oh ");
                                            ("suffix", `String " there");
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "SvgSelector");
                                            ("value", `String "<svg/>");
                                          ];
                                        `Assoc
                                          [
                                            ("type", `String "FragmentSelector");
                                            ("value", `String "page=2");
                                            ( "conformsTo",
                                              `String
                                                "http://tools.ietf.org/rfc/rfc3778"
                                            );
                                          ];
                                      ] );
                                  ("motivation", `String "linking");
                                ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "creates what is submitted, and it stops being pending once \
               recorded";
            transport =
              {
                answers = Refuses;
                replies =
                  Some
                    [
                      ( "mark:create-request",
                        [ `Assoc [ ("annotationId", `String "ann-new") ] ] );
                    ];
                delay_ms = Some 1000;
              };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Say
                  {
                    say = "mark:requested";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "hello");
                              ] );
                          ("motivation", `String "commenting");
                        ];
                  };
                Say
                  {
                    say = "mark:submit";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ("motivation", `String "commenting");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "hello");
                              ] );
                          ( "body",
                            `List
                              [
                                `Assoc
                                  [
                                    ("type", `String "TextualBody");
                                    ("value", `String "a comment");
                                    ("purpose", `String "commenting");
                                  ];
                              ] );
                        ];
                  };
                String;
                Sent_payloads
                  {
                    sent = "mark:create-request";
                    payloads =
                      [
                        `Assoc
                          [
                            ("resourceId", `String "res-1");
                            ( "request",
                              `Assoc
                                [
                                  ("motivation", `String "commenting");
                                  ( "target",
                                    `Assoc
                                      [
                                        ("source", `String "res-1");
                                        ( "selector",
                                          `Assoc
                                            [
                                              ( "type",
                                                `String "TextQuoteSelector" );
                                              ("exact", `String "hello");
                                            ] );
                                      ] );
                                  ( "body",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("type", `String "TextualBody");
                                            ("value", `String "a comment");
                                            ("purpose", `String "commenting");
                                          ];
                                      ] );
                                ] );
                          ];
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "pendingAnnotation",
                              `Assoc
                                [
                                  ( "selector",
                                    `Assoc
                                      [
                                        ("type", `String "TextQuoteSelector");
                                        ("exact", `String "hello");
                                      ] );
                                  ("motivation", `String "commenting");
                                ] );
                          ] );
                      ];
                  };
                Pass { pass = Integer 1002 };
                String;
                Expect
                  { expect = [ ("unit", [ ("pendingAnnotation", `Null) ]) ] };
              ];
          };
          {
            unit = "mark";
            case =
              "keeps its pending annotation when another creation is recorded";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Say
                  {
                    say = "mark:requested";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "hello");
                              ] );
                          ("motivation", `String "commenting");
                        ];
                  };
                String;
                Deliver
                  {
                    deliver = "mark:create-ok";
                    correlation_id = Some "somebody-else";
                    payload =
                      `Assoc
                        [
                          ( "response",
                            `Assoc [ ("annotationId", `String "ann-other") ] );
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "pendingAnnotation",
                              `Assoc
                                [
                                  ( "selector",
                                    `Assoc
                                      [
                                        ("type", `String "TextQuoteSelector");
                                        ("exact", `String "hello");
                                      ] );
                                  ("motivation", `String "commenting");
                                ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "says a creation that failed, and keeps the annotation pending";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:create-error" ];
            steps =
              [
                Say
                  {
                    say = "mark:requested";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "hello");
                              ] );
                          ("motivation", `String "commenting");
                        ];
                  };
                Say
                  {
                    say = "mark:submit";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ("motivation", `String "commenting");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "hello");
                              ] );
                          ( "body",
                            `List
                              [
                                `Assoc
                                  [
                                    ("type", `String "TextualBody");
                                    ("value", `String "a comment");
                                    ("purpose", `String "commenting");
                                  ];
                              ] );
                        ];
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "mark:create-error";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ( "$has",
                                  `Assoc [ ("resourceId", `String "res-1") ] );
                              ];
                        };
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "pendingAnnotation",
                              `Assoc
                                [
                                  ( "selector",
                                    `Assoc
                                      [
                                        ("type", `String "TextQuoteSelector");
                                        ("exact", `String "hello");
                                      ] );
                                  ("motivation", `String "commenting");
                                ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "delegates the job it is asked for, on its own resource, and \
               shows its progress";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc
                            [
                              ("motivation", `String "commenting");
                              ("instructions", `String "the dates");
                              ("tone", `String "scholarly");
                              ("density", `Int 3);
                              ("language", `String "fr");
                            ] );
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "commenting");
                            ("progress", `Null);
                          ] );
                      ];
                  };
                Sent_payloads
                  {
                    sent = "job:create";
                    payloads =
                      [
                        `Assoc
                          [
                            ("jobType", `String "mark");
                            ("resourceId", `String "res-1");
                            ( "params",
                              `Assoc
                                [
                                  ("motivation", `String "commenting");
                                  ("instructions", `String "the dates");
                                  ("tone", `String "scholarly");
                                  ("density", `Int 3);
                                  ("language", `String "fr");
                                ] );
                          ];
                      ];
                  };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 40);
                          ("progress", `Assoc [ ("percentage", `Int 40) ]);
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "commenting");
                            ("progress", `Assoc [ ("percentage", `Int 40) ]);
                          ] );
                      ];
                  };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `Null);
                            ("progress", `Assoc [ ("percentage", `Int 40) ]);
                          ] );
                      ];
                  };
                Invoke { invoke = "dismissProgress"; of_ = "unit"; args = [] };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `Null); ("progress", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "holds its delegated job's id from the queue's answer to the \
               job's end";
            transport = { answers = Never; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Expect { expect = [ ("unit", [ ("jobId", `Null) ]) ] };
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `Null) ]) ] };
                Answer
                  {
                    answer = "job:create";
                    nth = 0;
                    reply = "job:created";
                    payload =
                      `Assoc
                        [ ("response", `Assoc [ ("jobId", `String "job-1") ]) ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `String "job-1") ]) ] };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 40);
                          ("progress", `Assoc [ ("percentage", `Int 40) ]);
                        ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `String "job-1") ]) ] };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                        ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `Null) ]) ] };
              ];
          };
          {
            unit = "mark";
            case =
              "forgets the id of a delegated job that fails, and of the last \
               job when another is asked for";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `String "job-1") ]) ] };
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("error", `String "the model refused");
                        ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `Null) ]) ] };
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("jobId", `String "job-1") ]) ] };
              ];
          };
          {
            unit = "mark";
            case = "begins each delegated job without the last one's progress";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 40);
                          ("progress", `Assoc [ ("percentage", `Int 40) ]);
                        ];
                  };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `Null);
                            ("progress", `Assoc [ ("percentage", `Int 40) ]);
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "highlighting");
                            ("progress", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "clears a delegated job that fails, and says no silence of it";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:delegate-timeout" ];
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 40);
                          ("progress", `Assoc [ ("percentage", `Int 40) ]);
                        ];
                  };
                String;
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("error", `String "the model refused");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `Null); ("progress", `Null);
                          ] );
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Heard { heard = [] };
              ];
          };
          {
            unit = "mark";
            case =
              "keeps a cancelled job's progress and its motivation, and says \
               it was cancelled";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 60);
                          ("progress", `Assoc [ ("percentage", `Int 60) ]);
                        ];
                  };
                String;
                Queue_reply
                  {
                    queue_reply = "job:status-requested";
                    response =
                      `Assoc
                        [
                          ("status", `String "cancelled");
                          ( "metadata",
                            `Assoc
                              [
                                ("id", `String "job-1");
                                ("type", `String "mark");
                                ( "userId",
                                  `String "did:web:example.org:users:alice" );
                                ("created", `String "2026-10-01T00:00:00.000Z");
                                ("retryCount", `Int 0);
                                ("maxRetries", `Int 1);
                              ] );
                          ( "params",
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("motivation", `String "highlighting");
                              ] );
                          ("startedAt", `String "2026-10-01T00:00:01.000Z");
                          ("completedAt", `String "2026-10-01T00:00:05.000Z");
                        ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "jobSilenceMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `Null);
                            ("progress", `Assoc [ ("percentage", `Int 60) ]);
                          ] );
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("progressMotivation", `String "highlighting");
                            ( "failure",
                              `Assoc [ ("code", `String "job.cancelled") ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "clears the motivation of a failed job's progress, and says why \
               it ended";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 30);
                          ("progress", `Assoc [ ("percentage", `Int 30) ]);
                        ];
                  };
                String;
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("error", `String "the model refused");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `Null); ("progress", `Null);
                          ] );
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("progressMotivation", `Null);
                            ( "failure",
                              `Assoc [ ("code", `String "job.failed") ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "holds the motivation its progress is of until the progress is \
               dismissed";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Expect
                  { expect = [ ("unit", [ ("progressMotivation", `Null) ]) ] };
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [ ("progressMotivation", `String "highlighting") ] );
                      ];
                  };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 100);
                          ("progress", `Assoc [ ("percentage", `Int 100) ]);
                        ];
                  };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `Null);
                            ("progress", `Assoc [ ("percentage", `Int 100) ]);
                          ] );
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [ ("progressMotivation", `String "highlighting") ] );
                      ];
                  };
                Invoke { invoke = "dismissProgress"; of_ = "unit"; args = [] };
                String;
                Expect
                  { expect = [ ("unit", [ ("progressMotivation", `Null) ]) ] };
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "commenting") ] );
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [ ("progressMotivation", `String "commenting") ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "holds why a job ended until it is dismissed or another begins, \
               and a completion is no failure";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Expect { expect = [ ("unit", [ ("failure", `Null) ]) ] };
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("error", `String "the model refused");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "failure",
                              `Assoc [ ("code", `String "job.failed") ] );
                          ] );
                      ];
                  };
                Invoke { invoke = "dismissProgress"; of_ = "unit"; args = [] };
                String;
                Expect { expect = [ ("unit", [ ("failure", `Null) ]) ] };
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Say
                  {
                    say = "job:fail";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("error", `String "the model refused");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "failure",
                              `Assoc [ ("code", `String "job.failed") ] );
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("failure", `Null) ]) ] };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                        ];
                  };
                String;
                Expect { expect = [ ("unit", [ ("failure", `Null) ]) ] };
              ];
          };
          {
            unit = "mark";
            case =
              "delegates a highlighting job, holds its motivation, and says \
               that motivation has gone quiet";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:delegate-timeout" ];
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "highlighting");
                            ("progress", `Null);
                          ] );
                      ];
                  };
                Sent_payloads
                  {
                    sent = "job:create";
                    payloads =
                      [
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ( "params",
                                    `Assoc
                                      [ ("motivation", `String "highlighting") ]
                                  );
                                ] );
                          ];
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some 1000;
                        };
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "mark:delegate-timeout";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("motivation", `String "highlighting");
                              ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "delegates a commenting job, holds its motivation, and says that \
               motivation has gone quiet";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:delegate-timeout" ];
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc
                            [
                              ("motivation", `String "commenting");
                              ("tone", `String "scholarly");
                            ] );
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "commenting");
                            ("progress", `Null);
                          ] );
                      ];
                  };
                Sent_payloads
                  {
                    sent = "job:create";
                    payloads =
                      [
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ( "params",
                                    `Assoc
                                      [
                                        ("motivation", `String "commenting");
                                        ("tone", `String "scholarly");
                                      ] );
                                ] );
                          ];
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some 1000;
                        };
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "mark:delegate-timeout";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("motivation", `String "commenting");
                              ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "delegates a assessing job, holds its motivation, and says that \
               motivation has gone quiet";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:delegate-timeout" ];
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc
                            [
                              ("motivation", `String "assessing");
                              ("tone", `String "critical");
                            ] );
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "assessing");
                            ("progress", `Null);
                          ] );
                      ];
                  };
                Sent_payloads
                  {
                    sent = "job:create";
                    payloads =
                      [
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ( "params",
                                    `Assoc
                                      [
                                        ("motivation", `String "assessing");
                                        ("tone", `String "critical");
                                      ] );
                                ] );
                          ];
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some 1000;
                        };
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "mark:delegate-timeout";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("motivation", `String "assessing");
                              ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "delegates a linking job, holds its motivation, and says that \
               motivation has gone quiet";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:delegate-timeout" ];
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc
                            [
                              ("motivation", `String "linking");
                              ("entityTypes", `List [ `String "Person" ]);
                            ] );
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "linking");
                            ("progress", `Null);
                          ] );
                      ];
                  };
                Sent_payloads
                  {
                    sent = "job:create";
                    payloads =
                      [
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ( "params",
                                    `Assoc
                                      [
                                        ("motivation", `String "linking");
                                        ( "entityTypes",
                                          `List [ `String "Person" ] );
                                      ] );
                                ] );
                          ];
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some 1000;
                        };
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "mark:delegate-timeout";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("motivation", `String "linking");
                              ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "delegates a tagging job, holds its motivation, and says that \
               motivation has gone quiet";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:delegate-timeout" ];
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc
                            [
                              ("motivation", `String "tagging");
                              ("schemaId", `String "s1");
                              ("categories", `List [ `String "claim" ]);
                            ] );
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "tagging");
                            ("progress", `Null);
                          ] );
                      ];
                  };
                Sent_payloads
                  {
                    sent = "job:create";
                    payloads =
                      [
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ( "params",
                                    `Assoc
                                      [
                                        ("motivation", `String "tagging");
                                        ("schemaId", `String "s1");
                                        ("categories", `List [ `String "claim" ]);
                                      ] );
                                ] );
                          ];
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some 1000;
                        };
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "mark:delegate-timeout";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("motivation", `String "tagging");
                              ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case = "clears a delegated job that could not be started";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `Null); ("progress", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "says once that a delegated job has gone quiet, and keeps \
               following it";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:delegate-timeout" ];
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some (-1000);
                        };
                  };
                Heard { heard = [] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "highlighting");
                            ("progress", `Null);
                          ] );
                      ];
                  };
                Pass { pass = Integer 2000 };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "mark:delegate-timeout";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("motivation", `String "highlighting");
                              ];
                        };
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "highlighting");
                            ("progress", `Assoc [ ("percentage", `Int 0) ]);
                          ] );
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = Some 3.;
                          plus_ms = None;
                        };
                  };
                Heard { heard = [] };
                Say
                  {
                    say = "job:complete";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `Null);
                            ("progress", `Assoc [ ("percentage", `Int 0) ]);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "counts a delegated job's silence from the last thing it said";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:delegate-timeout" ];
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some (-10000);
                        };
                  };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 10);
                          ("progress", `Assoc [ ("percentage", `Int 10) ]);
                        ];
                  };
                String;
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some (-10000);
                        };
                  };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 20);
                          ("progress", `Assoc [ ("percentage", `Int 20) ]);
                        ];
                  };
                String;
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some (-10000);
                        };
                  };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 30);
                          ("progress", `Assoc [ ("percentage", `Int 30) ]);
                        ];
                  };
                String;
                Heard { heard = [] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "highlighting");
                            ("progress", `Assoc [ ("percentage", `Int 30) ]);
                          ] );
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some 1000;
                        };
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "mark:delegate-timeout";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("motivation", `String "highlighting");
                              ];
                        };
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "highlighting");
                            ("progress", `Assoc [ ("percentage", `Int 30) ]);
                          ] );
                      ];
                  };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 50);
                          ("progress", `Assoc [ ("percentage", `Int 50) ]);
                        ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = None;
                          plus_ms = Some 1000;
                        };
                  };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "mark:delegate-timeout";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("motivation", `String "highlighting");
                              ];
                        };
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "counts a delegated job's silence past a frame on its channels \
               that is refused, and says it once, when it falls due";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:delegate-timeout" ];
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = Some 0.5;
                          plus_ms = None;
                        };
                  };
                Deliver
                  {
                    deliver = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                        ];
                  };
                String;
                Heard { heard = [] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("delegatingMotivation", `String "highlighting");
                            ("progress", `Null);
                          ] );
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = Some 0.5;
                          plus_ms = Some (-1);
                        };
                  };
                Heard { heard = [] };
                Pass { pass = Integer 1 };
                Heard
                  {
                    heard =
                      [
                        {
                          channel = "mark:delegate-timeout";
                          correlation_id = None;
                          payload =
                            `Assoc
                              [
                                ("resourceId", `String "res-1");
                                ("motivation", `String "highlighting");
                              ];
                        };
                      ];
                  };
                Deliver
                  {
                    deliver = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                        ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Heard { heard = [] };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [ ("delegatingMotivation", `String "highlighting") ]
                        );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case =
              "units of two resources on one client each answer for their own, \
               and what is asked of one moves no other";
            transport =
              {
                answers = Refuses;
                replies =
                  Some
                    [
                      ( "mark:create-request",
                        [ `Assoc [ ("annotationId", `String "ann-new") ] ] );
                      ("job:create", [ `Assoc [ ("jobId", `String "job-a") ] ]);
                    ];
                delay_ms = None;
              };
            made =
              [
                ( "first",
                  {
                    resource_id = Some "res-a";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
                ( "second",
                  {
                    resource_id = Some "res-b";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Say
                  {
                    say = "mark:requested";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-a");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "hello");
                              ] );
                          ("motivation", `String "highlighting");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "first",
                          [
                            ( "pendingAnnotation",
                              `Assoc
                                [
                                  ( "selector",
                                    `Assoc
                                      [
                                        ("type", `String "TextQuoteSelector");
                                        ("exact", `String "hello");
                                      ] );
                                  ("motivation", `String "highlighting");
                                ] );
                          ] );
                      ];
                  };
                Expect
                  { expect = [ ("second", [ ("pendingAnnotation", `Null) ]) ] };
                Say
                  {
                    say = "mark:submit";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-a");
                          ("motivation", `String "commenting");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "hello");
                              ] );
                          ( "body",
                            `List
                              [
                                `Assoc
                                  [
                                    ("type", `String "TextualBody");
                                    ("value", `String "a comment");
                                    ("purpose", `String "commenting");
                                  ];
                              ] );
                        ];
                  };
                String;
                Sent_payloads
                  {
                    sent = "mark:create-request";
                    payloads =
                      [
                        `Assoc
                          [
                            ("$has", `Assoc [ ("resourceId", `String "res-a") ]);
                          ];
                      ];
                  };
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "first";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Sent_payloads
                  {
                    sent = "job:create";
                    payloads =
                      [
                        `Assoc
                          [
                            ( "$has",
                              `Assoc
                                [
                                  ("jobType", `String "mark");
                                  ("resourceId", `String "res-a");
                                ] );
                          ];
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "first",
                          [
                            ("delegatingMotivation", `String "highlighting");
                            ("progressMotivation", `String "highlighting");
                          ] );
                        ( "second",
                          [
                            ("delegatingMotivation", `Null);
                            ("progressMotivation", `Null);
                          ] );
                      ];
                  };
                Invoke { invoke = "dismissProgress"; of_ = "second"; args = [] };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "first",
                          [
                            ("delegatingMotivation", `String "highlighting");
                            ("progressMotivation", `String "highlighting");
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case = "acts on what it hears in the order it was said";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Say
                  {
                    say = "mark:requested";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "first");
                              ] );
                          ("motivation", `String "highlighting");
                        ];
                  };
                Invoke { invoke = "cancelPending"; of_ = "unit"; args = [] };
                Say
                  {
                    say = "mark:requested";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "last");
                              ] );
                          ("motivation", `String "commenting");
                        ];
                  };
                String;
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "pendingAnnotation",
                              `Assoc
                                [
                                  ( "selector",
                                    `Assoc
                                      [
                                        ("type", `String "TextQuoteSelector");
                                        ("exact", `String "last");
                                      ] );
                                  ("motivation", `String "commenting");
                                ] );
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "mark";
            case = "disposed, is inert, and leaves the client's bus alone";
            transport = { answers = Jobs; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = Some "res-1";
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = Some [ "mark:delegate-timeout"; "mark:create-error" ];
            steps =
              [
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                String;
                Dispose { dispose = "unit" };
                Say
                  {
                    say = "mark:requested";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "hello");
                              ] );
                          ("motivation", `String "commenting");
                        ];
                  };
                Say
                  {
                    say = "mark:submit";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("source", `String "res-1");
                          ("motivation", `String "commenting");
                          ( "selector",
                            `Assoc
                              [
                                ("type", `String "TextQuoteSelector");
                                ("exact", `String "hello");
                              ] );
                          ( "body",
                            `List
                              [
                                `Assoc
                                  [
                                    ("type", `String "TextualBody");
                                    ("value", `String "a comment");
                                    ("purpose", `String "commenting");
                                  ];
                              ] );
                        ];
                  };
                Say
                  {
                    say = "job:report-progress";
                    correlation_id = None;
                    payload =
                      `Assoc
                        [
                          ("resourceId", `String "res-1");
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 40);
                          ("progress", `Assoc [ ("percentage", `Int 40) ]);
                        ];
                  };
                Invoke
                  {
                    invoke = "requestDelegate";
                    of_ = "unit";
                    args =
                      [
                        ( "params",
                          `Assoc [ ("motivation", `String "highlighting") ] );
                      ];
                  };
                Pass
                  {
                    pass =
                      Object
                        {
                          timing = "delegateSilenceMs";
                          times = Some 2.;
                          plus_ms = None;
                        };
                  };
                Ended
                  {
                    ended =
                      [
                        ( "unit",
                          [
                            "pendingAnnotation";
                            "delegatingMotivation";
                            "progress";
                          ] );
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [ ("pendingAnnotation", `Null); ("progress", `Null) ]
                        );
                      ];
                  };
                Heard { heard = [] };
                Sent_count { sent = "job:create"; count = 1 };
                Sent_count { sent = "mark:create-request"; count = 0 };
                Bus_destroyed { bus_destroyed = false };
              ];
          };
          {
            unit = "sessionSignals";
            case = "begins with nothing raised";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("sessionEnded", `Null);
                            ("permissionDenied", `Null);
                            ("kbIdentityConflict", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "sessionSignals";
            case = "raises each notice, and acknowledging one clears it alone";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "notifySessionEnded";
                    of_ = "unit";
                    args = [ ("reason", `String "expired") ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "sessionEnded",
                              `Assoc [ ("reason", `String "expired") ] );
                            ("permissionDenied", `Null);
                            ("kbIdentityConflict", `Null);
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "notifyPermissionDenied";
                    of_ = "unit";
                    args = [ ("detail", `String "only an admin may do that") ];
                  };
                Invoke
                  {
                    invoke = "notifyKbIdentityConflict";
                    of_ = "unit";
                    args =
                      [
                        ( "conflict",
                          `Assoc
                            [
                              ("expectedDid", `String "did:web:kb.example.org");
                              ( "observedDid",
                                `String "did:web:other.example.org" );
                            ] );
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "sessionEnded",
                              `Assoc [ ("reason", `String "expired") ] );
                            ( "permissionDenied",
                              `Assoc
                                [
                                  ("detail", `String "only an admin may do that");
                                ] );
                            ( "kbIdentityConflict",
                              `Assoc
                                [
                                  ( "expectedDid",
                                    `String "did:web:kb.example.org" );
                                  ( "observedDid",
                                    `String "did:web:other.example.org" );
                                ] );
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "acknowledgeSessionEnded";
                    of_ = "unit";
                    args = [];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("sessionEnded", `Null);
                            ( "permissionDenied",
                              `Assoc
                                [
                                  ("detail", `String "only an admin may do that");
                                ] );
                            ( "kbIdentityConflict",
                              `Assoc
                                [
                                  ( "expectedDid",
                                    `String "did:web:kb.example.org" );
                                  ( "observedDid",
                                    `String "did:web:other.example.org" );
                                ] );
                          ] );
                      ];
                  };
                Invoke
                  {
                    invoke = "acknowledgePermissionDenied";
                    of_ = "unit";
                    args = [];
                  };
                Invoke
                  {
                    invoke = "acknowledgeKbIdentityConflict";
                    of_ = "unit";
                    args = [];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("sessionEnded", `Null);
                            ("permissionDenied", `Null);
                            ("kbIdentityConflict", `Null);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "sessionSignals";
            case =
              "says a session ended for its credential being refused, and a \
               permission refused with no detail";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Invoke
                  {
                    invoke = "notifySessionEnded";
                    of_ = "unit";
                    args = [ ("reason", `String "refused") ];
                  };
                Invoke
                  {
                    invoke = "notifyPermissionDenied";
                    of_ = "unit";
                    args = [ ("detail", `Null) ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ( "sessionEnded",
                              `Assoc [ ("reason", `String "refused") ] );
                            ("permissionDenied", `Assoc [ ("detail", `Null) ]);
                          ] );
                      ];
                  };
              ];
          };
          {
            unit = "sessionSignals";
            case = "disposed, ends every notice and raises nothing more";
            transport = { answers = Refuses; replies = None; delay_ms = None };
            made =
              [
                ( "unit",
                  {
                    resource_id = None;
                    locale = None;
                    delay_ms = None;
                    debounce_ms = None;
                    initial_query = None;
                  } );
              ];
            listen = None;
            steps =
              [
                Dispose { dispose = "unit" };
                Invoke
                  {
                    invoke = "notifySessionEnded";
                    of_ = "unit";
                    args = [ ("reason", `String "expired") ];
                  };
                Invoke
                  {
                    invoke = "notifyPermissionDenied";
                    of_ = "unit";
                    args = [ ("detail", `String "no") ];
                  };
                Invoke
                  {
                    invoke = "notifyKbIdentityConflict";
                    of_ = "unit";
                    args =
                      [
                        ( "conflict",
                          `Assoc
                            [
                              ("expectedDid", `String "did:web:kb.example.org");
                              ( "observedDid",
                                `String "did:web:other.example.org" );
                            ] );
                      ];
                  };
                Ended
                  {
                    ended =
                      [
                        ( "unit",
                          [
                            "sessionEnded";
                            "permissionDenied";
                            "kbIdentityConflict";
                          ] );
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [
                            ("sessionEnded", `Null);
                            ("permissionDenied", `Null);
                            ("kbIdentityConflict", `Null);
                          ] );
                      ];
                  };
              ];
          };
        ];
    }
