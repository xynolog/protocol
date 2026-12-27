(* Who works here (JOBS.md § job:register-workers, § job:workers-requested): an
   account says which workers it runs, the whole list each time, and is told what
   they hold; a copy that comes late changes nothing; and anybody can ask who
   takes what. *)

open Xynolog_conformance
open Support
open Case

(* An account that no other case has said anything of. *)
let account w = D.worker w ("account-" ^ Fresh.uuid ())

let accounts reader =
  let answer = D.request reader "job:workers-requested" (`Assoc []) in
  if not answer.ok then D.refused_with "job:workers-requested" answer;
  Check.list (D.response answer []) [ "accounts" ]

(* What [reader] is told of [c]'s account, if anything. *)
let told_of reader (c : D.client) =
  List.find_opt
    (fun said -> Check.at said [ "account" ] = str c.did)
    (accounts reader)

let says_it_runs what reader c workers =
  match told_of reader c with
  | Some said -> Check.equal what (`List workers) (Check.at said [ "workers" ])
  | None -> failwith (what ^ ": nothing is said of the account")

let limits =
  `Assoc [ ("contextTokens", `Int 200_000); ("maxOutputTokens", `Int 64_000) ]

(* One that works with an engine, as its program lists it once its provider has
   said the model's limits. *)
let with_an_engine id =
  match D.entry ~id [ D.marks "linking"; D.yields ] with
  | `Assoc said ->
      `Assoc
        (said
        @ [
            ( "engine",
              `Assoc [ ("provider", str "anthropic"); ("model", str "a-model") ]
            );
            ("limits", limits);
          ])
  | other -> other

let the_whole_list w =
  let c = account w and reader = D.person w "reader" in
  member_is "what is said of an account that has said nothing" None
    (told_of reader c);
  let held = D.registered c [ with_an_engine (Fresh.uuid ()) ] in
  Check.equal "what an account that never claimed holds" (`List []) (`List held);
  let first = [ with_an_engine (Fresh.uuid ()); D.entry [ D.yields ] ] in
  ignore (D.registered c first : Yojson.Safe.t list);
  says_it_runs "its workers" reader c first;
  is_time "when it said so" (Option.get (told_of reader c)) [ "registeredAt" ];
  let second = [ D.entry ~id:(Fresh.uuid ()) [ D.marks "commenting" ] ] in
  ignore (D.registered c second : Yojson.Safe.t list);
  says_it_runs "its workers, which it said again" reader c second;
  ignore (D.registered c [] : Yojson.Safe.t list);
  says_it_runs "its workers, once it runs none" reader c []

let each_account w =
  let one = account w and other = account w in
  let reader = D.person w "reader" in
  let of_one = [ D.entry ~id:(Fresh.uuid ()) [ D.yields ] ]
  and of_other = [ D.entry ~id:(Fresh.uuid ()) [ D.marks "assessing" ] ] in
  ignore (D.registered one of_one : Yojson.Safe.t list);
  ignore (D.registered other of_other : Yojson.Safe.t list);
  says_it_runs "the first's workers" reader one of_one;
  says_it_runs "the other's" reader other of_other

(* The numbers of one client say which of its lists is the later, whichever comes
   last; another client's begin anew. *)
let late_copy w =
  let c = account w and reader = D.person w "reader" in
  let entry () = [ D.entry ~id:(Fresh.uuid ()) [ D.yields ] ] in
  let first = entry () and second = entry () and third = entry () in
  ignore (D.registered c ~number:1 first : Yojson.Safe.t list);
  ignore (D.registered c ~number:2 second : Yojson.Safe.t list);
  ignore (D.registered c ~number:1 first : Yojson.Safe.t list);
  says_it_runs "its workers, after a late copy" reader c second;
  let next_run = D.client w c.token c.did [] in
  ignore (D.registered next_run ~number:1 third : Yojson.Safe.t list);
  says_it_runs "its workers, once its next client has said" reader c third

let held_is what expected held =
  let sorted_by_job = List.sort compare in
  Check.equal what (`List (sorted_by_job expected)) (`List (sorted_by_job held))

let that_one_holds (h : D.held) worker =
  `Assoc
    [ ("jobId", str h.id); ("worker", worker); ("attempt", `Int h.attempt) ]

let what_they_hold w =
  let creator = D.person w "creator" in
  let c = account w in
  let asked () = ignore (mark creator [ motivation "commenting" ] : string) in
  let claims () =
    asked ();
    D.claimed c [ D.marks "commenting" ]
  in
  let first = claims () and second = claims () in
  let by_id = D.taken c (mark creator [ motivation "commenting" ]) in
  let worker_of (h : D.held) = Check.at h.job [ "worker" ] in
  Check.that "each claimed as a worker of its own"
    (worker_of first <> worker_of second);
  let holds what expected =
    held_is what
      (List.map (fun h -> that_one_holds h (worker_of h)) expected)
      (D.registered c [])
  in
  (* Neither is on the list that is said now, as when a program starts anew. *)
  holds "what its workers hold" [ first; second ];
  ignore (D.complete ~result:counts first : Yojson.Safe.t);
  holds "what they hold once one is done" [ second ];
  ignore (D.stopped creator second.id : Yojson.Safe.t);
  holds "what they hold once a stop is asked for" [ second ];
  ignore (D.release second : Yojson.Safe.t);
  holds "what they hold once the last is let go of" [];
  ignore (D.release by_id : Yojson.Safe.t)

(* The next run of a program ends what the last one left. *)
let ends_what_was_left w =
  let creator = D.person w "creator" in
  let c = account w in
  ignore (mark creator [ motivation "assessing" ] : string);
  let left = D.claimed c [ D.marks "assessing" ] in
  let next_run = D.client w c.token c.did [] in
  match D.registered next_run [ D.entry ~id:(Fresh.uuid ()) [ D.yields ] ] with
  | [ held ] ->
      let answer =
        D.request next_run "job:settle"
          (`Assoc
             [
               ("jobId", Check.at held [ "jobId" ]);
               ("attempt", Check.at held [ "attempt" ]);
               ("outcome", str "failed");
               ("error", str "the program that was doing this is gone");
               ("failureClass", str "transient");
             ])
      in
      let job = D.must_accept "job:settle" answer in
      Check.equal "the job ended" (str left.id) (str (D.id_of job));
      is_job "the job, which waits again" "pending" job
  | held -> failwith ("it is told of " ^ Check.shown (`List held))

let filter job_type params =
  `Assoc [ ("jobType", str job_type); ("params", `Assoc params) ]

(* What a worker cannot say it takes. *)
let at_the_door =
  [
    ("takes no job", []);
    ("takes mark jobs of no motivation", [ `Assoc [ ("jobType", str "mark") ] ]);
    ( "takes a motivation that is none",
      [ filter "mark" [ motivation "unheard-of" ] ] );
    ("yields, and does not say what", [ `Assoc [ ("jobType", str "yield") ] ]);
    ( "yields what no job yields",
      [ filter "yield" [ ("yields", str "thumbnail") ] ] );
    ( "makes texts, and does not say of which media type",
      [ filter "yield" [ ("yields", str "anchored-text") ] ] );
    ( "makes texts of a media type whose text is its own bytes",
      [ D.texts "text/markdown" ] );
    ( "names a media type for a resource that is yielded",
      [
        filter "yield"
          [ ("yields", str "resource"); ("mediaType", str "application/pdf") ];
      ] );
    ( "states a field no filter states",
      [
        filter "yield"
          [ ("yields", str "resource"); ("title", str "A generated resource") ];
      ] );
  ]

let refuses accepts w =
  let c = account w in
  let reply =
    D.offered c "job:register-workers"
      (`Assoc
         [
           ("client", str c.client_id);
           ("number", `Int 1);
           ("workers", `List [ D.entry ~id:(Fresh.uuid ()) accepts ]);
         ])
  in
  Check.equal
    ("the gateway's answer: " ^ Call.shown reply.text)
    (`Int 400) (`Int reply.status);
  member_is "what is said of the account" None (told_of (D.person w "reader") c)

let tests implementations =
  with_dispatcher implementations "job:register-workers"
    ([
       case
         "takes the whole list of an account's workers in place of its last, \
          with the engine each works with, and tells it to whoever asks"
         the_whole_list;
       case "keeps each account's list by itself" each_account;
       case "changes nothing by a copy that comes after a later list" late_copy;
       case
         "is answered with the jobs that the account's workers hold, whichever \
          list they claimed under, and with none that it took by its id"
         what_they_hold;
       case "lets the next run of a program end what the last one left"
         ends_what_was_left;
     ]
    @ List.map
        (fun (what, accepts) ->
          case
            (Printf.sprintf "is refused at the gateway where a worker %s" what)
            (refuses accepts))
        at_the_door)
