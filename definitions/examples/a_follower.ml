(* The steps of the corpus by which a client asks for a job and follows it: the
   job of these cases is job-1, which the client asks for and the observer
   `job` follows. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case
include Steps

(* A job of the client's own for the highlights of that resource. *)
let pending = A_job.pending ~resource ~asker
let running = A_job.running ~resource ~asker
let complete = A_job.complete ~resource ~asker
let failed = A_job.failed ~resource ~asker
let cancelled = A_job.cancelled ~resource ~asker
let waiting = pending 1 ~revision:1
let queued job = answered ~correlation:"c1" "job:created" job

let given (_, job) =
  Reaches
    {
      reaches = "job";
      state = `Assoc [ ("status", `String "ready"); ("value", job) ];
    }

let fails error =
  Reaches
    {
      reaches = "job";
      state = `Assoc [ ("status", `String "failed"); ("error", `Assoc error) ];
    }

let failed_as code = fails [ ("code", `String code) ]
let completes = Completes { completes = "job" }

(* Long enough for whatever the client would have asked to reach the
   gateway. *)
let asks_nothing = Quiet { quiet = 300 }

let asks_for_the_status ~as_ =
  Bus_fetch
    {
      fetch = "job:status-requested";
      payload = Some (`Assoc [ ("jobId", `String "job-1") ]);
      as_;
    }

(* The stream drops, [meanwhile], and is open again. *)
let across_a_drop meanwhile =
  [
    Backend { backend = Down; with_ = None; turned_away = None };
    State { state = Reconnecting };
  ]
  @ meanwhile
  @ [
      Backend { backend = Up; with_ = None; turned_away = None };
      State { state = Open };
    ]

(* What the client sends for the job it asks for, whose key it made. *)
let asks_for job =
  Bus_fetch
    {
      fetch = "job:create";
      payload = Some (`Assoc [ ("key", variable "_"); ("job", `Assoc job) ]);
      as_ = "c1";
    }

let opened ~listening =
  [
    listens ("job:create" :: listening);
    driven "open"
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
    State { state = Open };
  ]

let case name ~about ~source ?(lets = []) ~listening steps =
  Author.case Places.Live name
    {
      about;
      source;
      planes = None;
      tier = Some Parity;
      telemetry = None;
      steps = lets @ opened ~listening @ steps;
    }

(* The client asks for the highlights of a resource. *)
let marks =
  let highlighting =
    ("params", `Assoc [ ("motivation", `String "highlighting") ])
  in
  [
    driven "markDelegate"
      [ ("observer", `String "job"); ("resource", resource); highlighting ];
    asks_for
      [ ("jobType", `String "mark"); ("resourceId", resource); highlighting ];
  ]

(* The client asks for a resource to be made, and gives up on whoever makes it
   after [stall_deadline] milliseconds without a word. *)
let what_is_to_be_made =
  Let
    {
      let_ =
        [
          ( "params",
            `Assoc
              [
                ("yields", `String "resource");
                ("title", `String "A generated resource");
                ("storageUri", `String "file://a-summary.md");
                ( "context",
                  `Assoc
                    [
                      ( "focus",
                        `Assoc
                          [
                            ("kind", `String "resource");
                            ( "resource",
                              `Assoc
                                [
                                  ("@context", `String "https://schema.org/");
                                  ("@id", `String "res-one");
                                  ("name", `String "one");
                                  ("representations", `List []);
                                ] );
                          ] );
                      ( "graph",
                        `Assoc [ ("nodes", `List []); ("edges", `List []) ] );
                      ("metadata", `Assoc []);
                    ] );
              ] );
        ];
    }

let generation ~stall_deadline =
  [
    driven "yieldDelegate"
      [
        ("observer", `String "job");
        ("params", variable "params");
        ("stallDeadlineMs", `Int stall_deadline);
      ];
    asks_for [ ("jobType", `String "yield"); ("params", variable "params") ];
  ]

let generation_of = `String "res-one"
