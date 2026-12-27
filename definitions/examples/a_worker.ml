(* The steps of the corpus by which a worker says what it is, claims a job,
   does it and ends it. The worker of these cases takes the highlights of a
   resource, and job-1 is what it is given first. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case
include Steps

let this_worker = variable "worker"

let highlights : json =
  `Assoc
    [
      ("jobType", `String "mark");
      ("params", `Assoc [ ("motivation", `String "highlighting") ]);
    ]

(* Job [n] as this worker holds it, and as it stands after. *)
let held ?verb ?(resource = resource) ?asked ?retries ?reached ?attempt ?last
    ?percentage ?stop_asked n =
  A_job.running ?verb ~resource ~asker ?asked ?retries ?reached ~holder:asker
    ~worker:this_worker ?attempt ?last ?percentage ?stop_asked n

let waiting ?(resource = resource) ?asked ?retries ?last n =
  A_job.pending ~resource ~asker ?asked ?retries ?last n

let done_ ?verb ?(resource = resource) ?asked ?retries ?percentage ?says n =
  A_job.complete ?verb ~resource ~asker ?asked ?retries ~holder:asker
    ?percentage ?says n

let failed ?verb ?(resource = resource) ?asked ?retries ?error n =
  A_job.failed ?verb ~resource ~asker ?asked ?retries ~holder:asker ?error n

(* Stopped by its holder, as somebody asked. *)
let cancelled n =
  A_job.cancelled ~resource ~asker ~holder:asker ~percentage:(`Int 40) n

(* A job of another resource, which somebody asked for and nobody has. *)
let another ?asked n =
  A_job.pending ~resource:(variable "r2") ~asker ?asked n ~revision:1

(* What the worker's client sends. *)

let sent ?(status = 202) ?(client = "clientId") ?(anew = false) ?correlation
    channel payload =
  Wire
    {
      wire = "POST /bus/emit";
      at = None;
      status = Some status;
      params = None;
      body =
        Some
          (`Assoc
             ([ ("channel", `String channel); ("payload", `Assoc payload) ]
             @ (match correlation with
               | Some name ->
                   [
                     ( "correlationId",
                       if anew then fresh name else variable name );
                   ]
               | None -> [])
             @ [ ("clientId", variable client) ]));
      token = None;
      headers = None;
      answer = None;
      as_ = None;
      follows = None;
      waited = None;
    }

(* What a worker's stream names, with [commits] what a commit reads, and the
   channels of each resource it was told to follow. *)
let subscribes ?(client = "clientId") ?(commits = false) ?(scoped = []) () =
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
               ("clientId", variable client);
               ( "global",
                 `List
                   (List.map
                      (fun name -> `String name)
                      ([
                         "job:announce";
                         "job:claim-failed";
                         "job:claimed";
                         "job:register-workers-failed";
                         "job:register-workers-ok";
                         "job:settle-failed";
                         "job:settle-ok";
                         "job:status-failed";
                         "job:status-result";
                       ]
                      @
                      if commits then [ "mark:commit-failed"; "mark:commit-ok" ]
                      else [])) );
               ( "scoped",
                 `List
                   (List.map
                      (fun (scope, channels) ->
                        `Assoc
                          [ ("scope", scope); ("channels", variable channels) ])
                      scoped) );
               ("pendingReplies", `List []);
             ]);
      token = None;
      headers = None;
      answer = None;
      as_ = None;
      follows = None;
      waited = None;
    }

let opens ?client ?commits ?(timing = []) () =
  [
    driven "open"
      ((match commits with
         | Some true -> [ ("commits", `Bool true) ]
         | Some false | None -> [])
      @ [
          ( "timing",
            `Assoc
              ([ ("reconnectMs", `Int 50); ("lazyRemoveMs", `Int 50) ]
              @ List.map (fun (name, ms) -> (name, `Int ms)) timing) );
        ]);
    subscribes ?client ?commits ();
    State { state = Open };
  ]

(* The stream drops, and is open again. *)
let reopens =
  [
    Backend { backend = Cut; with_ = None; turned_away = None };
    Wire
      {
        wire = "POST /bus/subscribe";
        at = None;
        status = Some 200;
        params = None;
        body = None;
        token = None;
        headers = None;
        answer = None;
        as_ = None;
        follows = None;
        waited = None;
      };
    State { state = Open };
  ]

(* The worker as its client lists it: with the id it claims by, or without one
   once it takes no more. *)
let listed ?(claims = true) ?(accepts = [ highlights ]) more : json =
  `Assoc
    ((if claims then [ ("id", this_worker) ] else [])
    @ [ ("accepts", `List accepts) ]
    @ more)

let registers ?client ?(run = "run") ?(as_ = listed []) number =
  sent ?client
    ~correlation:(Printf.sprintf "%s-%d" run number)
    "job:register-workers"
    [
      ("client", variable run);
      ("number", `Int number);
      ("workers", `List [ as_ ]);
    ]

let holding ?(worker = this_worker) ?(attempt = 1) n : json =
  `Assoc
    [
      ("jobId", `String (A_job.numbered n));
      ("worker", worker);
      ("attempt", `Int attempt);
    ]

(* The queue has the list, and says what those workers hold. *)
let registered ?(run = "run") ?(holds = []) number =
  emitted
    ~correlation:(Printf.sprintf "%s-%d" run number)
    "job:register-workers-ok"
    [ ("response", `Assoc [ ("held", `List holds) ]) ]

let claims ?client ?anew correlation =
  sent ?client ?anew ~correlation "job:claim" [ ("worker", this_worker) ]

let refused ?code ~correlation channel message =
  emitted ~correlation channel
    (("message", `String message)
    :: (match code with Some code -> [ ("code", `String code) ] | None -> []))

let nothing_waits correlation =
  refused ~correlation ~code:"none-pending" "job:claim-failed"
    "No pending job matches"

(* The worker claims and is given nothing. *)
let finds_nothing ?client correlation =
  [ claims ?client correlation; nothing_waits correlation ]

let quiet ms = Quiet { quiet = ms }

(* The driver is given its worker, which claims once it is listed. *)
let starts ?(accepts = [ highlights ]) ?(says = []) () =
  [
    driven "claim" (("accepts", `List accepts) :: says);
    registers 1 ~as_:(listed ~accepts says);
    registered 1;
    claims "c1";
  ]

(* The members of a job, and of what it holds. *)
let members = function `Assoc members -> members | _ -> []
let at name json = List.assoc_opt name (members json)

let its name json =
  match at name json with
  | Some value -> value
  | None -> invalid_arg ("the job of a case has no " ^ name)

let beside context =
  Option.to_list (Option.map (fun it -> ("context", it)) context)

(* A reply put on the stream by itself: one the gateway would not have taken, or
   one that carries no trace. *)
let carried ~correlation ?(beside = []) channel payload =
  Backend
    {
      backend = Carry;
      with_ =
        Some
          [
            ( "frame",
              `Assoc
                ([
                   ("channel", `String channel);
                   ("correlationId", variable correlation);
                   ("payload", `Assoc payload);
                 ]
                @ beside) );
          ];
      turned_away = None;
    }

(* The queue gives the worker a job. With [traced] false the frame carries no
   trace. *)
let given ?(traced = true) ?context correlation (_, job) =
  let response = [ ("response", `Assoc (("job", job) :: beside context)) ] in
  if traced then emitted ~correlation "job:claimed" response
  else carried ~correlation "job:claimed" response

(* What the worker says it holds, read from the job it was given. *)
let holds ?context (id, job) =
  let metadata = its "metadata" job in
  let params = members (its "params" job) @ beside context in
  let left name nothing = Option.value (at name metadata) ~default:nothing in
  Claimed
    {
      claimed =
        `Assoc
          [
            ("jobId", `String id);
            ("jobType", its "type" metadata);
            ("resourceId", List.assoc "resourceId" params);
            ("params", `Assoc params);
            ("attempt", its "attempt" job);
            ("completedUnits", left "completedUnits" (`List []));
            ("unitCursors", left "unitCursors" (`Assoc []));
            ("retryCount", its "retryCount" metadata);
            ("maxRetries", its "maxRetries" metadata);
            ("description", `Assoc (List.remove_assoc "resourceId" params));
          ];
    }

let takes ?traced ?context correlation job =
  [ given ?traced ?context correlation job; holds ?context job ]

(* What everything said for a job names. *)
let named (id, job) = [ ("jobId", `String id); ("attempt", its "attempt" job) ]

let reports ?(says = []) job percentage =
  let progress = [ ("percentage", `Int percentage) ] in
  [
    driven "progress" (progress @ says);
    sent "job:report-progress" (named job @ [ ("progress", `Assoc progress) ]);
  ]

type end_ = Completed | Failed | Released

let call = function
  | Completed -> "complete"
  | Failed -> "fail"
  | Released -> "release"

let outcome = function
  | Completed -> "completed"
  | Failed -> "failed"
  | Released -> "released"

(* The worker says how its attempt ended, on the wire alone. *)
let says ?client ?anew correlation job end_ what =
  sent ?client ?anew ~correlation "job:settle"
    (named job @ (("outcome", `String (outcome end_)) :: what))

(* Its code says so, and waits for the answer under the name [end]. [unsaid] is
   what only the driver is told. *)
let ends ?(also = []) ?(unsaid = []) correlation job end_ what =
  [
    driven ~as_:"end" (call end_) (what @ also @ unsaid);
    says correlation job end_ (what @ also);
  ]

let reply ?(accepted = true) (_, job) =
  [ ("accepted", `Bool accepted); ("job", job) ]

(* The queue answers the end with the job as it stands. *)
let is_ended ?accepted correlation job =
  emitted ~correlation "job:settle-ok"
    [ ("response", `Assoc (reply ?accepted job)) ]

let settles ?returns ?fails settles =
  Settles { settles; returns; fails; abandoned = None }

let is_told ?accepted job =
  settles "end" ~returns:(`Assoc (reply ?accepted job))

let fails_as ?(more = []) name code =
  settles name ~fails:(`Assoc (("code", `String code) :: more))

(* It ends its attempt, is told how the job stands, and claims again. *)
let finishes ?also ?(settle = "s1") job end_ what ~after ~next =
  ends ?also settle job end_ what
  @ [ is_ended settle after; is_told after; claims next ]

(* It found so many, and says the job is done. *)
let completes ?also ?settle ?(found = 2) job ~after ~next =
  finishes ?also ?settle job Completed
    [ ("result", `Assoc [ ("found", `Int found) ]) ]
    ~after ~next

let reports_refusal code =
  Refused { refused = `Assoc [ ("code", `String code) ] }

(* A refusal of the worker's own, of a reply it cannot read. *)
let reports_unreadable = Refused { refused = `Assoc [] }

let vitals ?(heard = `Null) ?(claimed = `Null) ?(finished = `Null)
    ?(active = `Null) ?(holds = `Null) ?(completed = 0) () =
  Driver
    {
      driver = "vitals";
      with_ = None;
      returns =
        Some
          (`Assoc
             [
               ("lastQueuedEventAt", heard);
               ("lastClaimAt", claimed);
               ("lastFinishedAt", finished);
               ("lastActivityAt", active);
               ("activeJob", holds);
               ("jobsCompleted", `Int completed);
             ]);
      fails = None;
      as_ = None;
    }

let signalled n = Signalled { signalled = `String (A_job.numbered n) }
let stalled n = Stalled { stalled = `String (A_job.numbered n) }

let asks_for_its_status correlation n =
  sent ~correlation "job:status-requested"
    [ ("jobId", `String (A_job.numbered n)) ]

(* What a worker made its annotations with. *)
let used =
  ( "instrument",
    `List
      [
        `Assoc
          [
            ("name", `String "gemma3:27b");
            ("provider", `String "ollama");
            ("settings", `Assoc [ ("temperature", `Int 0) ]);
          ];
      ] )

let case name ~about ~source ?telemetry ?commits ?timing ?(listening = []) steps
    =
  Author.case Places.Worker name
    {
      about;
      source = "contract/WORKER-CONTRACT.md § " ^ source;
      planes = None;
      tier = None;
      telemetry;
      steps =
        listens
          ([ "job:register-workers"; "job:claim"; "job:settle" ] @ listening)
        :: opens ?commits ?timing ()
        @ steps;
    }
