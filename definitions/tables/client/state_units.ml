open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_state_units

(* What the cases of the jobs unit, and of a delegation's follower, are
   written with: a job as the queue has it, the frames that say one, and what
   is asked for and held. *)

open Definitions_examples.A_job

let announcement id stands =
  Deliver
    {
      deliver = "job:announce";
      correlation_id = None;
      payload = `Assoc (("jobId", `String id) :: stands);
    }

let announced (id, job) = announcement id [ ("job", job) ]

(* The queue has let go of job [n]. *)
let let_go n = announcement (numbered n) []

(* An announcement whose job says only that it has ended, which no client can
   read. *)
let announced_unreadably =
  announcement (numbered 1)
    [ ("job", `Assoc [ ("status", `String "complete") ]) ]

(* The place in the list just after job [n]. *)
let place n = `Assoc [ ("created", moment n); ("id", `String (numbered n)) ]

(* The [nth] page asked for: [jobs], where the queue has [total]. With
   [next], another begins after job [next]. *)
let page nth ?next ~total jobs =
  Answer
    {
      answer = "job:list-requested";
      nth;
      reply = "job:list-result";
      payload =
        `Assoc
          [
            ( "response",
              `Assoc
                ([
                   ("jobs", `List (List.map snd jobs));
                   ("total", `Int total);
                   ("limit", `Int 200);
                 ]
                @ match next with Some n -> [ ("next", place n) ] | None -> [])
            );
          ];
    }

let page_refused nth ?code message =
  Answer
    {
      answer = "job:list-requested";
      nth;
      reply = "job:list-failed";
      payload =
        `Assoc
          (("message", `String message)
          ::
          (match code with
          | Some code -> [ ("code", `String code) ]
          | None -> []));
    }

type page_asked = First | After of int

(* Every page asked for so far. *)
let pages_asked ?resource pages =
  Sent_payloads
    {
      sent = "job:list-requested";
      payloads =
        List.map
          (fun page ->
            `Assoc
              ((match resource with
                 | Some resource -> [ ("resourceId", `String resource) ]
                 | None -> [])
              @ (match page with
                | After n -> [ ("after", place n) ]
                | First -> [])
              @ [ ("limit", `Int 200) ]))
          pages;
    }

let holds ?failure ~is_listed jobs =
  Expect
    {
      expect =
        [
          ( "unit",
            [
              ( "state",
                `Assoc
                  ([
                     ("jobs", `List (List.map snd jobs));
                     ("isListed", `Bool is_listed);
                   ]
                  @
                  match failure with
                  | Some failure -> [ ("failure", `Assoc failure) ]
                  | None -> []) );
            ] );
        ];
    }

let passes ?times ?plus_ms timing =
  Pass { pass = Object { timing; times; plus_ms } }

(* What a request fails with that nothing is there to answer: the code on the
   wire, and what the unit says of it. *)
let nobody_answers = "nothing answers job:list-requested"
let unanswered nth = page_refused nth ~code:"peer-unavailable" nobody_answers

let was_unanswered =
  [
    ("code", `String "bus.peer-unavailable"); ("message", `String nobody_answers);
  ]

let jobs_case ?resource_id case steps =
  {
    unit = "jobs";
    case;
    transport = { answers = Never; replies = None; delay_ms = None };
    made =
      [
        ( "unit",
          {
            resource_id;
            locale = None;
            delay_ms = None;
            debounce_ms = None;
            initial_query = None;
          } );
      ];
    listen = None;
    steps;
  }

let jobs_cases =
  [
    jobs_case
      "asks for the jobs when it is made, and has them once they are answered, \
       those that have ended among them"
      [
        String;
        pages_asked [ First ];
        holds ~is_listed:false [];
        page 0 ~total:3
          [
            complete 1 ~revision:5;
            running 2 ~revision:3 ~percentage:(`Int 40);
            pending 3 ~revision:1;
          ];
        String;
        holds ~is_listed:true
          [
            complete 1 ~revision:5;
            running 2 ~revision:3 ~percentage:(`Int 40);
            pending 3 ~revision:1;
          ];
        pages_asked [ First ];
      ];
    jobs_case
      "holds its jobs oldest first, and by id among equals, whatever order \
       they come in"
      [
        String;
        page 0 ~total:1 [ pending 3 ~revision:1 ];
        String;
        announced (pending 2 ~id:"job-2b" ~revision:1);
        announced (pending 4 ~revision:1);
        announced (pending 2 ~id:"job-2a" ~revision:1);
        announced (pending 1 ~revision:1);
        String;
        holds ~is_listed:true
          [
            pending 1 ~revision:1;
            pending 2 ~id:"job-2a" ~revision:1;
            pending 2 ~id:"job-2b" ~revision:1;
            pending 3 ~revision:1;
            pending 4 ~revision:1;
          ];
      ];
    jobs_case
      "asks for the next page from where each says it begins, however few jobs \
       it gave, holds each page's as they come, and has listed them all with \
       the page that names no next"
      [
        String;
        page 0 ~next:3 ~total:6 [ pending 1 ~revision:1; pending 2 ~revision:1 ];
        String;
        pages_asked [ First; After 3 ];
        holds ~is_listed:false [ pending 1 ~revision:1; pending 2 ~revision:1 ];
        page 1 ~next:5 ~total:6 [];
        String;
        pages_asked [ First; After 3; After 5 ];
        holds ~is_listed:false [ pending 1 ~revision:1; pending 2 ~revision:1 ];
        page 2 ~total:6 [ pending 6 ~revision:1 ];
        String;
        holds ~is_listed:true
          [
            pending 1 ~revision:1; pending 2 ~revision:1; pending 6 ~revision:1;
          ];
        pages_asked [ First; After 3; After 5 ];
      ];
    jobs_case
      "holds a job from the moment it is announced, though a list read before \
       the job was made lacks it"
      [
        String;
        announced (pending 1 ~revision:1);
        String;
        holds ~is_listed:false [ pending 1 ~revision:1 ];
        page 0 ~total:0 [];
        String;
        holds ~is_listed:true [ pending 1 ~revision:1 ];
        pages_asked [ First ];
      ];
    jobs_case
      "takes each change of a job as it is announced, and the end of one it \
       never held, and asks for nothing"
      [
        String;
        page 0 ~total:0 [];
        String;
        announced (pending 1 ~revision:1);
        String;
        holds ~is_listed:true [ pending 1 ~revision:1 ];
        announced (running 1 ~revision:2);
        String;
        holds ~is_listed:true [ running 1 ~revision:2 ];
        announced (running 1 ~revision:3 ~percentage:(`Int 40));
        String;
        holds ~is_listed:true [ running 1 ~revision:3 ~percentage:(`Int 40) ];
        announced (pending 1 ~revision:4 ~retries:1);
        String;
        holds ~is_listed:true [ pending 1 ~revision:4 ~retries:1 ];
        announced (running 1 ~revision:5 ~retries:1);
        String;
        announced (running 1 ~revision:6 ~retries:1 ~stop_asked:true);
        String;
        holds ~is_listed:true
          [ running 1 ~revision:6 ~retries:1 ~stop_asked:true ];
        announced (complete 1 ~revision:7 ~retries:1);
        announced (failed 2 ~revision:9);
        announced (cancelled 3 ~revision:2);
        String;
        holds ~is_listed:true
          [
            complete 1 ~revision:7 ~retries:1;
            failed 2 ~revision:9;
            cancelled 3 ~revision:2;
          ];
        pages_asked [ First ];
      ];
    jobs_case
      "keeps the later of two copies of a job, by its revision, whichever way \
       the earlier one comes after it"
      [
        String;
        announced (running 1 ~revision:4 ~percentage:(`Int 80));
        announced (running 1 ~revision:3 ~percentage:(`Int 40));
        String;
        holds ~is_listed:false [ running 1 ~revision:4 ~percentage:(`Int 80) ];
        page 0 ~total:1 [ running 1 ~revision:2 ];
        String;
        holds ~is_listed:true [ running 1 ~revision:4 ~percentage:(`Int 80) ];
        announced (complete 1 ~revision:6);
        announced (running 1 ~revision:5 ~percentage:(`Int 95));
        String;
        holds ~is_listed:true [ complete 1 ~revision:6 ];
      ];
    jobs_case "lets go of a job when the queue says it has, and of no other"
      [
        String;
        page 0 ~total:3
          [
            complete 1 ~revision:3; running 2 ~revision:2; failed 3 ~revision:9;
          ];
        String;
        let_go 1;
        let_go 4;
        String;
        holds ~is_listed:true [ running 2 ~revision:2; failed 3 ~revision:9 ];
        pages_asked [ First ];
      ];
    jobs_case
      "does not take back, from a page that was on its way, a job the queue \
       has let go of since"
      [
        String;
        let_go 1;
        String;
        page 0 ~total:2 [ complete 1 ~revision:3; complete 2 ~revision:3 ];
        String;
        holds ~is_listed:true [ complete 2 ~revision:3 ];
        Reopen;
        String;
        let_go 2;
        String;
        holds ~is_listed:true [];
        page 1 ~total:1 [ complete 2 ~revision:3 ];
        String;
        holds ~is_listed:true [];
      ];
    jobs_case
      "lists again when its stream opens again and, once the list is whole, \
       lets go of each job it lacked, but of none announced since it began"
      [
        String;
        page 0 ~total:4
          [
            complete 1 ~revision:3;
            running 2 ~revision:2;
            pending 3 ~revision:1;
            complete 5 ~revision:3;
          ];
        String;
        Reopen;
        String;
        pages_asked [ First; First ];
        holds ~is_listed:true
          [
            complete 1 ~revision:3;
            running 2 ~revision:2;
            pending 3 ~revision:1;
            complete 5 ~revision:3;
          ];
        announced (pending 4 ~revision:1);
        announced (complete 5 ~revision:3);
        page 1 ~next:2 ~total:2 [ running 2 ~revision:4 ~percentage:(`Int 60) ];
        String;
        pages_asked [ First; First; After 2 ];
        holds ~is_listed:true
          [
            complete 1 ~revision:3;
            running 2 ~revision:4 ~percentage:(`Int 60);
            pending 3 ~revision:1;
            pending 4 ~revision:1;
            complete 5 ~revision:3;
          ];
        page 2 ~total:2 [ complete 3 ~revision:3 ];
        String;
        holds ~is_listed:true
          [
            running 2 ~revision:4 ~percentage:(`Int 60);
            complete 3 ~revision:3;
            pending 4 ~revision:1;
            complete 5 ~revision:3;
          ];
        pages_asked [ First; First; After 2 ];
      ];
    jobs_case
      "lists again on an announcement it cannot read, which may be of any job"
      [
        String;
        page 0 ~total:2 [ running 1 ~revision:2; complete 2 ~revision:3 ];
        String;
        announced_unreadably;
        String;
        pages_asked [ First; First ];
        holds ~is_listed:true [ running 1 ~revision:2; complete 2 ~revision:3 ];
        page 1 ~total:1 [ complete 1 ~revision:3 ];
        String;
        holds ~is_listed:true [ complete 1 ~revision:3 ];
      ];
    jobs_case
      "begins its listing over on an announcement it cannot read, though it is \
       still listing, and reads no answer to what it asked before"
      [
        String;
        page 0 ~next:1 ~total:2 [ complete 1 ~revision:3 ];
        String;
        pages_asked [ First; After 1 ];
        announced_unreadably;
        String;
        pages_asked [ First; After 1; First ];
        page 1 ~total:2 [ pending 2 ~revision:1 ];
        String;
        holds ~is_listed:false [ complete 1 ~revision:3 ];
        page 2 ~total:1 [ running 2 ~revision:2 ];
        String;
        holds ~is_listed:true [ running 2 ~revision:2 ];
        pages_asked [ First; After 1; First ];
      ];
    jobs_case
      "gives up a listing its stream dropped under for the one that follows, \
       and says nothing of its failure"
      [
        String;
        Reopen;
        String;
        pages_asked [ First; First ];
        page 1 ~total:1 [ pending 1 ~revision:1 ];
        String;
        holds ~is_listed:true [ pending 1 ~revision:1 ];
        passes "busRequestTimeoutMs" ~plus_ms:1000;
        passes "jobAskAgainMs" ~plus_ms:1000;
        holds ~is_listed:true [ pending 1 ~revision:1 ];
        pages_asked [ First; First ];
      ];
    jobs_case
      "says why a listing failed that may yet succeed, lists again after \
       jobAskAgainMs, and says no more of it once one is whole"
      [
        String;
        passes "busRequestTimeoutMs" ~plus_ms:1000;
        holds ~is_listed:false ~failure:[ ("code", `String "bus.timeout") ] [];
        pages_asked [ First ];
        passes "jobAskAgainMs" ~plus_ms:(-2000);
        pages_asked [ First ];
        Pass { pass = Integer 3000 };
        pages_asked [ First; First ];
        holds ~is_listed:false ~failure:[ ("code", `String "bus.timeout") ] [];
        unanswered 1;
        String;
        holds ~is_listed:false ~failure:was_unanswered [];
        passes "jobAskAgainMs" ~plus_ms:1000;
        pages_asked [ First; First; First ];
        page 2 ~next:1 ~total:2 [ pending 1 ~revision:1 ];
        String;
        holds ~is_listed:false ~failure:was_unanswered [ pending 1 ~revision:1 ];
        page 3 ~total:2 [ pending 2 ~revision:1 ];
        String;
        holds ~is_listed:true [ pending 1 ~revision:1; pending 2 ~revision:1 ];
      ];
    jobs_case
      "lets go of nothing at a listing that failed, and lists again from the \
       first page"
      [
        String;
        page 0 ~total:2 [ pending 1 ~revision:1; pending 2 ~revision:1 ];
        String;
        Reopen;
        String;
        page 1 ~next:1 ~total:2 [ pending 1 ~revision:1 ];
        String;
        pages_asked [ First; First; After 1 ];
        unanswered 2;
        String;
        holds ~is_listed:true ~failure:was_unanswered
          [ pending 1 ~revision:1; pending 2 ~revision:1 ];
        passes "jobAskAgainMs" ~plus_ms:1000;
        pages_asked [ First; First; After 1; First ];
      ];
    jobs_case
      "lists at once on an announcement it cannot read while it waits to list \
       again, and lists no second time"
      [
        String;
        unanswered 0;
        String;
        announced_unreadably;
        String;
        pages_asked [ First; First ];
        page 1 ~total:1 [ pending 1 ~revision:1 ];
        String;
        holds ~is_listed:true [ pending 1 ~revision:1 ];
        passes "jobAskAgainMs" ~plus_ms:1000;
        pages_asked [ First; First ];
      ];
    jobs_case
      "says why a listing was refused for good, and lists again only when its \
       stream opens again"
      [
        String;
        page_refused 0 "the store is damaged";
        String;
        holds ~is_listed:false
          ~failure:
            [
              ("code", `String "bus.rejected");
              ("message", `String "the store is damaged");
            ]
          [];
        passes "jobAskAgainMs" ~times:3.;
        pages_asked [ First ];
        Reopen;
        String;
        pages_asked [ First; First ];
        page 1 ~total:0 [];
        String;
        holds ~is_listed:true [];
      ];
    jobs_case ~resource_id:"res-1"
      "of one resource, asks for its jobs and holds no other's"
      [
        String;
        pages_asked ~resource:"res-1" [ First ];
        announced (pending 1 ~revision:1);
        announced (pending 2 ~resource:(`String "res-2") ~revision:1);
        String;
        holds ~is_listed:false [ pending 1 ~revision:1 ];
        page 0 ~next:1 ~total:2 [ pending 1 ~revision:1 ];
        String;
        pages_asked ~resource:"res-1" [ First; After 1 ];
        page 1 ~total:2 [ pending 3 ~revision:1 ];
        String;
        holds ~is_listed:true [ pending 1 ~revision:1; pending 3 ~revision:1 ];
        Reopen;
        String;
        pages_asked ~resource:"res-1" [ First; After 1; First ];
      ];
    jobs_case "disposed while it waits to list again, asks no more"
      [
        String;
        unanswered 0;
        String;
        Dispose { dispose = "unit" };
        passes "jobAskAgainMs" ~times:2.;
        pages_asked [ First ];
      ];
    jobs_case "disposed, is inert, and leaves the client's bus alone"
      [
        String;
        page 0 ~total:2 [ running 1 ~revision:2; complete 2 ~revision:3 ];
        String;
        announced_unreadably;
        String;
        pages_asked [ First; First ];
        Dispose { dispose = "unit" };
        page 1 ~next:3 ~total:4 [ running 1 ~revision:3; pending 3 ~revision:1 ];
        announced (complete 1 ~revision:4);
        let_go 2;
        announced_unreadably;
        String;
        Reopen;
        passes "jobAskAgainMs" ~times:2.;
        Ended { ended = [ ("unit", [ "state" ]) ] };
        holds ~is_listed:true [ running 1 ~revision:2; complete 2 ~revision:3 ];
        pages_asked [ First; First ];
        Bus_destroyed { bus_destroyed = false };
      ];
  ]

(* A unit's delegation, whose job the queue answers with job-1, and its
   follower. Nothing is answered but by a step. *)

let delegation_case ?(listen = None) ?(locale = "en") unit case steps =
  {
    unit;
    case;
    transport = { answers = Never; replies = None; delay_ms = None };
    made =
      [
        ( "unit",
          {
            resource_id = (if unit = "mark" then Some "res-1" else None);
            locale = (if unit = "yield" then Some locale else None);
            delay_ms = None;
            debounce_ms = None;
            initial_query = None;
          } );
      ];
    listen;
    steps;
  }

(* The parameters of a mark job for [motivation]: those it cannot be without. *)
let motivated motivation =
  `Assoc
    (("motivation", `String motivation)
    ::
    (match motivation with
    | "linking" -> [ ("entityTypes", `List [ `String "Person" ]) ]
    | "tagging" ->
        [
          ("schemaId", `String "s1"); ("categories", `List [ `String "claim" ]);
        ]
    | _ -> []))

let delegate ?(of_ = "unit") args =
  Invoke { invoke = "requestDelegate"; of_; args }

let marks_asked_for motivation = delegate [ ("params", motivated motivation) ]
let marks_asked = marks_asked_for "highlighting"
let generate args = Invoke { invoke = "generate"; of_ = "unit"; args }
let the_generation = ("params", `Assoc [ ("$fixture", `String "generation") ])

(* A generation that may say nothing for five seconds. *)
let generation_asked =
  generate [ the_generation; ("stallDeadlineMs", `Int 5000) ]

(* The queue's answer to the [nth] job asked for. *)
let queued ?(nth = 0) (_, job) =
  Answer
    {
      answer = "job:create";
      nth;
      reply = "job:created";
      payload = `Assoc [ ("response", job) ];
    }

let not_queued ?(nth = 0) message =
  Answer
    {
      answer = "job:create";
      nth;
      reply = "job:create-failed";
      payload = `Assoc [ ("message", `String message) ];
    }

let waiting = pending 1 ~revision:1
let generation_waiting = pending 1 ~verb:Yield ~revision:1
let marks_followed = [ marks_asked; String; queued waiting; String ]

let generation_followed =
  [ generation_asked; String; queued generation_waiting; String ]

let dismissed = Invoke { invoke = "dismissJob"; of_ = "unit"; args = [] }

(* What the unit holds. *)
let unit_holds members = Expect { expect = [ ("unit", members) ] }
let shown = function Some (_, job) -> ("job", job) | None -> ("job", `Null)

let because = function
  | Some code -> ("failure", `Assoc [ ("code", `String code) ])
  | None -> ("failure", `Null)

(* A mark unit whose delegation is on its way, for [motivation], or has ended. *)
let marks ?(motivation = "highlighting") job =
  unit_holds
    [ ("delegatingMotivation", `String motivation); shown job; because None ]

let marks_over ?code job =
  unit_holds [ ("delegatingMotivation", `Null); shown job; because code ]

(* And a generation. *)
let generates job =
  unit_holds [ ("isGenerating", `Bool true); shown job; because None ]

let generated ?code job =
  unit_holds [ ("isGenerating", `Bool false); shown job; because code ]

let status_asked count = Sent_count { sent = "job:status-requested"; count }

let status nth (_, job) =
  Answer
    {
      answer = "job:status-requested";
      nth;
      reply = "job:status-result";
      payload = `Assoc [ ("response", job) ];
    }

let status_refused nth ~code message =
  Answer
    {
      answer = "job:status-requested";
      nth;
      reply = "job:status-failed";
      payload = `Assoc [ ("message", `String message); ("code", `String code) ];
    }

let status_unanswered nth =
  status_refused nth ~code:"peer-unavailable"
    "nothing answers job:status-requested"

let not_found nth = status_refused nth ~code:"not-found" "Job not found"
let not_given_up = Sent_count { sent = "job:cancel-requested"; count = 0 }

let given_up =
  Sent_payloads
    {
      sent = "job:cancel-requested";
      payloads = [ `Assoc [ ("jobId", `String (numbered 1)) ] ];
    }

let after ms = Pass { pass = Integer ms }

(* A mark unit's notice that nothing is heard of its job. *)
let went_quiet motivation =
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
                  ("motivation", `String motivation);
                ];
          };
        ];
    }

let quiet_heard = Some [ "mark:delegate-timeout" ]
let nothing_heard = Heard { heard = [] }
let jobs_asked_for payloads = Sent_payloads { sent = "job:create"; payloads }

(* What a delegation sends, whose key is of its client's making. *)
let having members = `Assoc [ ("$has", `Assoc members) ]
let is_asked_of_bob = jobs_asked_for [ having [ ("askedOf", bob) ] ]

let generated_in language =
  having
    [
      ( "job",
        having
          [
            ("jobType", `String "yield");
            ("params", having [ ("language", `String language) ]);
          ] );
    ]

let in_language language =
  generate
    [
      ( "params",
        `Assoc
          [
            ("yields", `String "resource");
            ("title", `String "A title");
            ("storageUri", `String "file://generated.md");
            ("context", `Assoc [ ("$fixture", `String "context") ]);
            ("language", `String language);
          ] );
    ]

let generation_done ?percentage n ~revision =
  complete n ~verb:Yield ?percentage ~revision ~says:[ resource_made "res-new" ]

let yield_cases =
  let running = running ~verb:Yield and failed = failed ~verb:Yield in
  let cancelled = cancelled ~verb:Yield in
  [
    delegation_case "yield" ~locale:"fr"
      "begins idle, and generates in its locale unless a language is stated"
      [
        generated None;
        generate [ the_generation ];
        in_language "de";
        in_language "";
        String;
        jobs_asked_for (List.map generated_in [ "fr"; "de"; "fr" ]);
      ];
    delegation_case "yield" "asks whoever it is told to"
      [ generate [ the_generation; ("askedOf", bob) ]; String; is_asked_of_bob ];
    delegation_case "yield"
      "shows its job from when the queue has it, as it stands at each change, \
       and as it ended"
      [
        generation_asked;
        String;
        generates None;
        queued generation_waiting;
        String;
        generates (Some generation_waiting);
        announced (running 1 ~revision:2);
        String;
        generates (Some (running 1 ~revision:2));
        announced (running 1 ~revision:3 ~percentage:(`Int 40));
        String;
        generates (Some (running 1 ~revision:3 ~percentage:(`Int 40)));
        announced (generation_done 1 ~percentage:(`Int 40) ~revision:4);
        String;
        generated (Some (generation_done 1 ~percentage:(`Int 40) ~revision:4));
      ];
    delegation_case "yield"
      "of two copies of its job keeps the later, whichever came last"
      (generation_followed
      @ [
          announced (running 1 ~revision:3 ~percentage:(`Int 40));
          announced (running 1 ~revision:2);
          String;
          generates (Some (running 1 ~revision:3 ~percentage:(`Int 40)));
        ]);
    delegation_case "yield"
      "says why its job failed, and holds the job and why until it is dismissed"
      (generation_followed
      @ [
          announced (failed 1 ~revision:3);
          String;
          generated ~code:"job.failed" (Some (failed 1 ~revision:3));
          dismissed;
          generated None;
        ]);
    delegation_case "yield"
      "says that its job was cancelled, and holds how far it came until it is \
       dismissed"
      (generation_followed
      @ [
          announced (cancelled 1 ~revision:3 ~percentage:(`Int 60));
          String;
          generated ~code:"job.cancelled"
            (Some (cancelled 1 ~revision:3 ~percentage:(`Int 60)));
          dismissed;
          generated None;
        ]);
    delegation_case "yield"
      "keeps generating while its job waits to be tried again, and shows why"
      (generation_followed
      @ [
          announced (running 1 ~revision:2);
          announced (pending 1 ~verb:Yield ~revision:3 ~retries:1);
          String;
          generates (Some (pending 1 ~verb:Yield ~revision:3 ~retries:1));
          announced (running 1 ~revision:4 ~retries:1);
          String;
          generates (Some (running 1 ~revision:4 ~retries:1));
        ]);
    delegation_case "yield"
      "shows nothing of the last job, and no more why it ended, once another \
       is asked for"
      (generation_followed
      @ [
          announced (failed 1 ~revision:3);
          String;
          generation_asked;
          generates None;
          String;
          queued ~nth:1 (pending 2 ~verb:Yield ~revision:1);
          String;
          generates (Some (pending 2 ~verb:Yield ~revision:1));
          announced (generation_done 2 ~revision:3);
          String;
          generated (Some (generation_done 2 ~revision:3));
          generation_asked;
          generates None;
        ]);
    delegation_case "yield"
      "stops generating when nothing is heard of its job, and holds that"
      (generation_followed
      @ [
          announced (running 1 ~revision:2);
          after 5000;
          generated ~code:"job.stalled" (Some (running 1 ~revision:2));
        ]);
    delegation_case "yield"
      "disposed, is inert, and leaves the client's bus alone"
      (generation_followed
      @ [
          Dispose { dispose = "unit" };
          announced (running 1 ~revision:2);
          generation_asked;
          dismissed;
          String;
          Ended { ended = [ ("unit", [ "isGenerating"; "job" ]) ] };
          generated (Some generation_waiting);
          Sent_count { sent = "job:create"; count = 1 };
          Bus_destroyed { bus_destroyed = false };
        ]);
  ]

let mark_cases =
  [
    delegation_case "mark"
      "delegates the job it is asked for, on its own resource"
      (let params =
         `Assoc
           [
             ("motivation", `String "commenting");
             ("instructions", `String "the dates");
             ("tone", `String "scholarly");
             ("density", `Int 3);
             ("language", `String "fr");
           ]
       in
       [
         delegate [ ("params", params) ];
         String;
         marks ~motivation:"commenting" None;
         jobs_asked_for
           [
             having
               [
                 ( "job",
                   `Assoc
                     [
                       ("jobType", `String "mark");
                       ("resourceId", `String "res-1");
                       ("params", params);
                     ] );
               ];
           ];
       ]);
    delegation_case "mark" "asks whoever it is told to"
      [
        delegate [ ("params", motivated "tagging"); ("askedOf", bob) ];
        String;
        is_asked_of_bob;
      ];
    delegation_case "mark"
      "shows its job from when the queue has it, as it stands at each change, \
       and as it ended until it is dismissed"
      [
        marks_over None;
        marks_asked;
        String;
        marks None;
        queued waiting;
        String;
        marks (Some waiting);
        announced (running 1 ~revision:2);
        String;
        marks (Some (running 1 ~revision:2));
        announced (running 1 ~revision:3 ~percentage:(`Int 40));
        String;
        marks (Some (running 1 ~revision:3 ~percentage:(`Int 40)));
        announced (complete 1 ~revision:4 ~percentage:(`Int 40));
        String;
        marks_over (Some (complete 1 ~revision:4 ~percentage:(`Int 40)));
        dismissed;
        marks_over None;
      ];
    delegation_case "mark"
      "says why its job failed, and holds the job and why until it is dismissed"
      (marks_followed
      @ [
          announced (failed 1 ~revision:3 ~percentage:(`Int 40));
          String;
          marks_over ~code:"job.failed"
            (Some (failed 1 ~revision:3 ~percentage:(`Int 40)));
          dismissed;
          marks_over None;
        ]);
    delegation_case "mark"
      "says that its job was cancelled, and holds how far it came until it is \
       dismissed"
      (marks_followed
      @ [
          announced (cancelled 1 ~revision:3 ~percentage:(`Int 60));
          String;
          marks_over ~code:"job.cancelled"
            (Some (cancelled 1 ~revision:3 ~percentage:(`Int 60)));
          dismissed;
          marks_over None;
        ]);
    delegation_case "mark"
      "shows nothing of the last job, and no more why it ended, once another \
       is asked for"
      (marks_followed
      @ [
          announced (failed 1 ~revision:3);
          String;
          marks_asked_for "commenting";
          marks ~motivation:"commenting" None;
          String;
          queued ~nth:1 (pending 2 ~revision:1);
          String;
          marks ~motivation:"commenting" (Some (pending 2 ~revision:1));
        ]);
    delegation_case "mark" "says why the queue took no job"
      [
        marks_asked;
        String;
        not_queued "no such resource";
        String;
        marks_over ~code:"bus.rejected" None;
      ];
    delegation_case "mark" ~listen:quiet_heard
      "says once that nothing is heard of its job, which it keeps following"
      (marks_followed
      @ [
          passes "delegateSilenceMs" ~plus_ms:(-1000);
          nothing_heard;
          after 2000;
          went_quiet "highlighting";
          marks (Some waiting);
          passes "delegateSilenceMs" ~times:3.;
          nothing_heard;
          announced (complete 1 ~revision:3);
          String;
          marks_over (Some (complete 1 ~revision:3));
        ]);
    delegation_case "mark" ~listen:quiet_heard
      "counts its job's silence from the last change of it, and says it again \
       only after another"
      (marks_followed
      @ List.concat_map
          (fun revision ->
            [
              passes "delegateSilenceMs" ~plus_ms:(-10000);
              announced (running 1 ~revision ~percentage:(`Int (revision * 10)));
              String;
            ])
          [ 2; 3; 4 ]
      @ [
          nothing_heard;
          passes "delegateSilenceMs" ~plus_ms:1000;
          went_quiet "highlighting";
          marks (Some (running 1 ~revision:4 ~percentage:(`Int 40)));
          announced (running 1 ~revision:5 ~percentage:(`Int 50));
          passes "delegateSilenceMs" ~plus_ms:1000;
          went_quiet "highlighting";
        ]);
    delegation_case "mark" ~listen:quiet_heard
      "counts its job's silence past an announcement it cannot read"
      (marks_followed
      @ [
          passes "delegateSilenceMs" ~times:0.5;
          announced_unreadably;
          String;
          nothing_heard;
          marks (Some waiting);
          passes "delegateSilenceMs" ~times:0.5 ~plus_ms:(-1);
          nothing_heard;
          after 1;
          went_quiet "highlighting";
        ]);
    {
      unit = "mark";
      case =
        "units of two resources on one client each answer for their own, and \
         what is asked of one moves no other";
      transport = { answers = Never; replies = None; delay_ms = None };
      made =
        List.map
          (fun (name, resource) ->
            ( name,
              {
                resource_id = Some resource;
                locale = None;
                delay_ms = None;
                debounce_ms = None;
                initial_query = None;
              } ))
          [ ("first", "res-a"); ("second", "res-b") ];
      listen = None;
      steps =
        (let highlight =
           ( "selector",
             `Assoc
               [
                 ("type", `String "TextQuoteSelector");
                 ("exact", `String "hello");
               ] )
         in
         let first_job = pending 1 ~resource:(`String "res-a") ~revision:1 in
         [
           Say
             {
               say = "mark:requested";
               correlation_id = None;
               payload =
                 `Assoc
                   [
                     ("source", `String "res-a");
                     highlight;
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
                           [ highlight; ("motivation", `String "highlighting") ]
                       );
                     ] );
                   ("second", [ ("pendingAnnotation", `Null) ]);
                 ];
             };
           Say
             {
               say = "mark:submit";
               correlation_id = None;
               payload =
                 `Assoc
                   [
                     ("source", `String "res-a");
                     ("motivation", `String "commenting");
                     highlight;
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
               payloads = [ having [ ("resourceId", `String "res-a") ] ];
             };
           delegate ~of_:"first" [ ("params", motivated "highlighting") ];
           String;
           queued first_job;
           String;
           Invoke { invoke = "dismissJob"; of_ = "second"; args = [] };
           String;
           Expect
             {
               expect =
                 [
                   ( "first",
                     [
                       ("delegatingMotivation", `String "highlighting");
                       shown (Some first_job);
                     ] );
                   ("second", [ ("delegatingMotivation", `Null); shown None ]);
                 ];
             };
         ]);
    };
  ]
  @ List.map
      (fun motivation ->
        delegation_case "mark" ~listen:quiet_heard
          (Printf.sprintf
             "delegates a %s job, and says that motivation when nothing is \
              heard of it"
             motivation)
          [
            marks_asked_for motivation;
            String;
            marks ~motivation None;
            jobs_asked_for
              [
                having [ ("job", having [ ("params", motivated motivation) ]) ];
              ];
            passes "delegateSilenceMs" ~plus_ms:1000;
            went_quiet motivation;
          ])
      [ "highlighting"; "commenting"; "assessing"; "linking"; "tagging" ]

(* A follower, whichever unit's it is. *)
let followed_cases =
  let follows = marks (Some waiting) in
  let running_generation = running ~verb:Yield in
  [
    delegation_case "mark"
      "asks for nothing, however long its job waits, runs and says nothing"
      (marks_followed
      @ [
          after 600000;
          announced (running 1 ~revision:2);
          after 600000;
          marks (Some (running 1 ~revision:2));
          status_asked 0;
        ]);
    delegation_case "mark"
      "ends with its own job, as that is announced, and asks for nothing"
      (marks_followed
      @ [
          announced (complete 2 ~revision:3);
          String;
          follows;
          announced (complete 1 ~revision:3);
          String;
          marks_over (Some (complete 1 ~revision:3));
          status_asked 0;
        ]);
    delegation_case "mark"
      "asks for its job's status once each time its stream opens again, and \
       ends as that says"
      (marks_followed
      @ [
          Reopen;
          String;
          status_asked 1;
          status 0 (running 1 ~revision:2);
          after 600000;
          marks (Some (running 1 ~revision:2));
          status_asked 1;
          Reopen;
          String;
          status_asked 2;
          status 1 (complete 1 ~revision:3);
          String;
          marks_over (Some (complete 1 ~revision:3));
          status_asked 2;
        ]);
    delegation_case "mark"
      "asks once for an announcement it cannot read, which may be of its job"
      (marks_followed
      @ [
          announced_unreadably;
          String;
          status_asked 1;
          status 0 (running 1 ~revision:2);
          after 600000;
          status_asked 1;
          announced_unreadably;
          String;
          status_asked 2;
          status 1 (cancelled 1 ~revision:3);
          String;
          marks_over ~code:"job.cancelled" (Some (cancelled 1 ~revision:3));
          status_asked 2;
        ]);
    delegation_case "mark"
      "asks once more, when an ask is answered, for all that had it ask \
       meanwhile"
      (marks_followed
      @ [
          Reopen;
          String;
          announced_unreadably;
          announced_unreadably;
          String;
          status_asked 1;
          status 0 (running 1 ~revision:2);
          String;
          status_asked 2;
          status 1 (running 1 ~revision:2);
          after 600000;
          marks (Some (running 1 ~revision:2));
          status_asked 2;
        ]);
    delegation_case "mark"
      "asks, once the queue has its job, for what it could not read before"
      [
        marks_asked;
        String;
        announced_unreadably;
        announced_unreadably;
        String;
        status_asked 0;
        queued waiting;
        String;
        status_asked 1;
      ];
    delegation_case "mark"
      "asks again jobAskAgainMs after an ask that failed and may yet be \
       answered, and ends when the queue has no such job"
      (marks_followed
      @ [
          Reopen;
          String;
          status_unanswered 0;
          passes "jobAskAgainMs" ~plus_ms:(-1);
          follows;
          status_asked 1;
          after 1;
          status_asked 2;
          not_found 1;
          String;
          marks_over ~code:"bus.not-found" (Some waiting);
          passes "jobAskAgainMs" ~times:2.;
          status_asked 2;
        ]);
    delegation_case "mark"
      "asks at once for what comes up while it waits to ask again, and asks no \
       second time"
      (marks_followed
      @ [
          Reopen;
          String;
          status_unanswered 0;
          String;
          Reopen;
          String;
          status_asked 2;
          status 1 (running 1 ~revision:2);
          passes "jobAskAgainMs" ~times:2.;
          marks (Some (running 1 ~revision:2));
          status_asked 2;
        ]);
    delegation_case "mark"
      "asks at once, when an ask fails, for what had it ask meanwhile, and \
       waits before it asks again for that"
      (marks_followed
      @ [
          Reopen;
          String;
          announced_unreadably;
          String;
          status_unanswered 0;
          String;
          status_asked 2;
          status_unanswered 1;
          passes "jobAskAgainMs" ~plus_ms:(-1);
          status_asked 2;
          after 1;
          follows;
          status_asked 3;
        ]);
    delegation_case "mark"
      "asks for its job's status when the queue says it has let go of the job, \
       and of no other"
      (marks_followed
      @ [
          let_go 2;
          String;
          status_asked 0;
          let_go 1;
          String;
          status_asked 1;
          not_found 0;
          String;
          marks_over ~code:"bus.not-found" (Some waiting);
        ]);
    delegation_case "mark"
      "disposed while its follower waits to ask again, asks no more"
      (marks_followed
      @ [
          Reopen;
          String;
          status_unanswered 0;
          String;
          Dispose { dispose = "unit" };
          passes "jobAskAgainMs" ~times:2.;
          Reopen;
          String;
          status_asked 1;
        ]);
    delegation_case "yield"
      "gives up on no generation that waits its turn, and lets one that runs \
       say nothing for the whole of its deadline, from when it is announced to \
       run and from each later change of it"
      (generation_followed
      @ [
          after 60000;
          generates (Some generation_waiting);
          not_given_up;
          announced (running_generation 1 ~revision:2);
          after 4999;
          announced (running_generation 1 ~revision:3 ~percentage:(`Int 40));
          after 4999;
          not_given_up;
          after 1;
          generated ~code:"job.stalled"
            (Some (running_generation 1 ~revision:3 ~percentage:(`Int 40)));
          given_up;
          status_asked 0;
        ]);
    delegation_case "yield"
      "gives up on no generation that waits to be tried again, and gives the \
       attempt that follows the whole deadline"
      (generation_followed
      @ [
          announced (running_generation 1 ~revision:2);
          after 4000;
          announced (pending 1 ~verb:Yield ~revision:3 ~retries:1);
          after 60000;
          not_given_up;
          announced (running_generation 1 ~revision:4 ~retries:1);
          after 4999;
          not_given_up;
          after 1;
          given_up;
        ]);
    delegation_case "yield"
      "takes no announcement for news that is no later than what it was told"
      (generation_followed
      @ [
          announced (pending 1 ~verb:Yield ~revision:4 ~retries:1);
          announced (running_generation 1 ~revision:3);
          after 60000;
          not_given_up;
          announced (running_generation 1 ~revision:5 ~retries:1);
          after 4000;
          announced (running_generation 1 ~revision:5 ~retries:1);
          announced (pending 1 ~verb:Yield ~revision:4 ~retries:1);
          after 999;
          not_given_up;
          after 1;
          given_up;
        ]);
    delegation_case "yield"
      "counts its deadline while a status says that its generation runs, and \
       not while one says that it waits, where no announcement did"
      (generation_followed
      @ [
          Reopen;
          String;
          status 0 (running_generation 1 ~revision:2);
          after 4000;
          Reopen;
          String;
          status 1 (pending 1 ~verb:Yield ~revision:3 ~retries:1);
          after 60000;
          not_given_up;
          Reopen;
          String;
          status 2 (running_generation 1 ~revision:4 ~retries:1);
          after 4999;
          not_given_up;
          after 1;
          given_up;
        ]);
  ]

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
         is `refuses` (every request is refused at once) or `never` (every \
         request reaches the gateway and is answered only by an `answer` \
         step); `replies` queues responses by operation, each given before the \
         rule; `delayMs` holds every reply that long. The client's stream \
         carries the replies and the broadcasts, never the requests it sent. \
         `made` names each unit the case builds, with what it is built from: a \
         gather, mark or beckon unit its `resourceId`, a jobs unit the \
         `resourceId` of the one resource it is of, or nothing where it is of \
         the knowledge base, a yield unit its `locale`, a hover dwell its \
         `delayMs`, saying what is hovered through the client's \
         `beckon.hover`, and a search pipeline its `debounceMs` and \
         `initialQuery`, each the pipeline's own when the case states none, \
         searching with the case's search, which records each query it is \
         asked and gives its answers when a step says. The session's signals \
         are made from nothing. `listen` names channels of the client's bus \
         read from the moment the units are made. `steps` run in order. \
         Driving: `say` publishes on the client's own bus, as a signal is; \
         `deliver` gives the client a frame from the wire, as another \
         participant's is; `answer` replies to the `nth` request sent on a \
         channel, on `reply`, under that request's correlation id; `invoke` \
         calls a method of the unit `of` names, with `args` by the method's \
         parameter names; `\"settle\"` lets what is ready run, and what that \
         makes ready, until nothing more is, and moves no time; `pass` \
         settles, then moves the clock, letting what falls due run to its end \
         as it does; `reopen` drops the client's stream and lets it open \
         again, moving the clock by however long that client waits first, \
         which over a transport of the test's own may be no time, so no case \
         has anything fall due meanwhile; `dispose` disposes the named unit; \
         `answerSearch` gives the `nth` query the case's search was asked an \
         answer: its `results`, or null for one still on its way (a query that \
         was abandoned has nobody to give it to). Checking: `expect` states, \
         for each named unit, what members hold now (it lets nothing run \
         first); `sent` lists every request sent on a channel so far, or gives \
         their `count`; `nothingSent` says no request was sent; `heard` lists \
         exactly what the `listen` channels carried since the units were made \
         or since the last `heard`, once what is ready has run; `ended` names \
         members whose readers have ended; `busDestroyed` says whether the \
         client's bus has ended; `searched` lists every query the case's \
         search has been asked so far. A duration is milliseconds, or \
         `{\"timing\": <a name of definitions/tables/client/timing.ml>}` with \
         `times` and `plusMs` to scale and move it. Values are as the wire \
         writes them, compared exactly: a state holding a wire model is \
         written as the wire writes it, ids are strings, none is null, and a \
         search pipeline's state is `{\"results\": […], \"isSearching\": …}`. \
         Two forms compare less: `{\"$has\": {…}}` matches an object holding \
         at least those members, and an error, whether it is all a state holds \
         or a member of what it holds, is written `{\"code\": …}`, \
         `{\"message\": …}` or both, and compared on those; a case states a \
         message only where the wire wrote it, never one an SDK or its test \
         double writes. `{\"$fixture\": name}` is the table's fixture of that \
         name. A `heard` entry gives the frame's `channel`, its `payload` and \
         its `correlationId`, which is absent when the frame carries none, or \
         `{\"sent\": <channel>, \"nth\": <n>}` for the id a request carried. \
         What a case cannot state stays a test of the SDK's own: the axioms, \
         which each SDK's harness checks, and how often a state wakes its \
         readers, which differs by language. The notices the session's signals \
         raise are client types: \
         definitions/schemas/client/types/session_ended.ml, \
         definitions/schemas/client/types/permission_denied.ml and \
         definitions/schemas/client/types/kb_identity_conflict.ml. \
         definitions/tables/client/surface.ml's `sessionNotices` module says \
         where each SDK declares them. The compiler holds each `expect` to \
         definitions/tables/client/surface.ml: each value a unit's member \
         holds is what the member's `gives` says, and null only where the \
         member may hold nothing. It holds each `answer` to the bus registry: \
         what they answer is an operation's request, and what they give is \
         what the reply's channel carries. That any other channel a case names \
         is the bus registry's, and each `timing` a name of the timing table, \
         no check reads yet.";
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
                ("yields", `String "resource");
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
                            ("job", `Null);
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
                announced (running 1 ~revision:2);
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
                          [ "pendingAnnotation"; "delegatingMotivation"; "job" ]
                        );
                      ];
                  };
                Expect
                  {
                    expect =
                      [
                        ( "unit",
                          [ ("pendingAnnotation", `Null); ("job", `Null) ] );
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
        ]
        @ yield_cases @ mark_cases @ jobs_cases @ followed_cases;
    }
