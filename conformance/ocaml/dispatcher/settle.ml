(* Ending an attempt (JOBS.md § job:settle, § Retries, § Checkpoints): its holder
   says that the work is done, that it failed, or that they let go of the job.
   What becomes of the job is the dispatcher's to decide, and is in the log of its
   resource. *)

open Xynolog_conformance
open Support
open Case

let not_before what later earlier =
  Check.that what (Ptime.compare later earlier >= 0)

(* ── Whose it is to say ───────────────────────────────────────────── *)

(* [answer] is that it is not so, and the job stands as it did. *)
let changes_nothing w (r : D.running) job answer =
  Check.equal "the job, as the answer gives it" job (not_so "job:settle" answer);
  unchanged w r.creator job

let by_its_holder_alone w =
  let r = D.running w in
  let another = D.worker w "another" in
  List.iter
    (fun by ->
      changes_nothing w r r.held.job
        (D.settle ~by r.held "completed" [ ("result", counts) ]))
    [ another; r.creator ];
  log_is w r.held.job [ "job:assigned" ];
  is_job "the job its holder ended" "complete"
    (D.complete ~result:counts r.held)

let for_the_open_attempt w =
  let r = D.running w in
  ignore (D.release r.held : Yojson.Safe.t);
  let second = D.taken ~last_attempt:1 r.held.holder r.held.id in
  Check.equal "the attempt it is in" (`Int 2) (`Int second.attempt);
  List.iter
    (fun held -> changes_nothing w r second.job (D.settle held "completed" []))
    [ r.held; { second with attempt = 3 } ];
  is_job "the job, ended in the attempt it is in" "complete" (D.complete second)

let of_a_job_nobody_holds w =
  let creator = D.person w "creator" in
  let job =
    D.asked_for ~resource_id:(D.resource_id ()) creator "mark"
      (`Assoc [ motivation "commenting" ])
  in
  let held : D.held =
    { holder = creator; id = D.id_of job; attempt = 1; job; context = None }
  in
  Check.equal "the job, which waits still" job
    (not_so "job:settle" (D.settle held "completed" []));
  log_is w job [];
  refused "job:settle" "job-not-found"
    (D.settle { held with id = Fresh.job_id () } "completed" [])

(* Each end of an attempt, and what says it. *)
let outcomes =
  [
    ("completed", []);
    ("failed", [ ("error", str "too late") ]);
    ("released", []);
  ]

let after_the_end w =
  let r = D.running w in
  let ended = D.complete ~result:counts r.held in
  List.iter
    (fun (outcome, members) ->
      if outcome <> "completed" then
        changes_nothing w r ended (D.settle r.held outcome members))
    outcomes;
  log_is w ended [ "job:assigned"; "job:completed" ]

(* ── The work is done ─────────────────────────────────────────────── *)

let completes w =
  let r = D.running w in
  D.report_progress r.held (D.percentage 60);
  ignore
    (D.announced w r.held.id "with its progress" (revision_is 3)
      : Yojson.Safe.t);
  D.makes w r.held.id (annotations 2);
  let ended = D.complete ~result:counts r.held in
  is_job "the job done" "complete" ended;
  Check.matching "it"
    [
      ("attempt", `Int 1);
      ("holder", str r.held.holder.did);
      ("startedAt", Check.at r.held.job [ "startedAt" ]);
      ("progress", D.percentage 60);
      ("result", counts);
      ("made", annotations 2);
    ]
    ended;
  not_before "it ended no earlier than it began"
    (moment ended [ "completedAt" ])
    (moment ended [ "startedAt" ]);
  last_event w ended "job:completed"
    [
      ("jobId", str r.held.id);
      ("jobType", str "mark");
      ("attempt", `Int 1);
      ("holder", str r.held.holder.did);
      ("result", counts);
    ];
  Check.equal "the job, as its status is answered" ended
    (D.status_of r.creator r.held.id)

let says_nothing_of_it w =
  let creator = D.person w "creator" and holder = D.person w "holder" in
  let held =
    D.taken holder (D.created creator "yield" (D.generation (D.resource_id ())))
  in
  let made = a_resource () in
  D.makes w held.id made;
  let ended = D.complete held in
  is_job "the job done" "complete" ended;
  lacks "it, of which its holder said nothing" ended [ "result" ];
  Check.equal "what was made, which the record says" made
    (Check.at ended [ "made" ]);
  match List.rev (D.log_of w ended) with
  | (_, said) :: _ -> lacks "the job:completed" said [ "result" ]
  | [] -> failwith "the log has no event of the job"

let results =
  [
    ( "a mark job's counts",
      D.highlighting,
      `Assoc
        [
          ("found", `Int 4);
          ("errors", `Int 1);
          ("byCategory", `Assoc [ ("Issue", `Int 2); ("Rule", `Int 1) ]);
          ("underReportedPieces", `Int 1);
          ("uncheckedPieces", `Int 2);
        ] );
    ("how a resource was written", D.Yield, written);
    ("what became of a text", D.Text, added);
    ( "that there was nothing to read",
      D.highlighting,
      `Assoc [ ("declined", `Bool true); ("reason", str "no-text-layer") ] );
    ( "that there was no text to add",
      D.Text,
      `Assoc [ ("declined", `Bool true); ("reason", str "encrypted") ] );
  ]

let kept_as_said job result w =
  let r = D.running ~job w in
  let ended = D.complete ~result r.held in
  Check.equal "the job's result" result (Check.at ended [ "result" ]);
  last_event w ended "job:completed" [ ("result", result) ]

let of_another_kind =
  [
    ("how a resource was written, of a mark job", D.highlighting, written);
    ("what became of a text, of a mark job", D.highlighting, added);
    ("a mark job's counts, of one that yields a resource", D.Yield, counts);
    ("what became of a text, of one that yields a resource", D.Yield, added);
    ("how a resource was written, of one that yields a text", D.Text, written);
  ]

let another_kinds_result job result w =
  let r = D.running ~job w in
  refused "job:settle" "result-of-another"
    (D.settle r.held "completed" [ ("result", result) ]);
  unchanged w r.creator r.held.job;
  log_is w r.held.job [ "job:assigned" ];
  is_job "the job, ended with no result" "complete" (D.complete r.held)

(* The job is its holder's still, who ends it with another. *)
let no_room_for_the_result w =
  let r = D.running w in
  let result =
    `Assoc
      [ ("found", `Int 1); ("byCategory", `Assoc [ (no_room_for (), `Int 1) ]) ]
  in
  refused "job:settle" "job-too-large"
    (D.settle r.held "completed" [ ("result", result) ]);
  unchanged w r.creator r.held.job;
  log_is w r.held.job [ "job:assigned" ];
  is_job "the job, ended with a result it has room for" "complete"
    (D.complete ~result:counts r.held)

(* ── It failed ────────────────────────────────────────────────────── *)

let classed word = [ ("failureClass", str word) ]

let without names = function
  | `Assoc members ->
      `Assoc (List.filter (fun (name, _) -> not (List.mem name names)) members)
  | other -> failwith (Check.shown other ^ " is no object")

(* The job waits again after [held], as the [failures]th that failed. *)
let waits_again w (held : D.held) job =
  is_job "the job" "pending" job;
  List.iter
    (fun member -> lacks "the job, which nobody holds" job [ member ])
    [
      "attempt"; "holder"; "worker"; "startedAt"; "heardAt"; "progress"; "made";
    ];
  Check.equal "what is told of the job"
    (without [ "revision"; "retryCount" ] (Check.at held.job [ "metadata" ]))
    (without
       [ "revision"; "retryCount"; "completedUnits"; "unitCursors" ]
       (Check.at job [ "metadata" ]));
  Check.equal "the job announced" job
    (D.announced w held.id "as it waits again" (revision_is (revision_of job)))

let failed_once (job, failure_class) w =
  let r = D.running ~job w in
  let error = "the model timed out" in
  let extra = Option.fold ~none:[] ~some:classed failure_class in
  let back = D.fail ~extra r.held error in
  waits_again w r.held back;
  Check.equal "the retries it has spent" (`Int 1)
    (Check.at back [ "metadata"; "retryCount" ]);
  let last = Check.at back [ "lastAttempt" ] in
  is_time "when the attempt ended" last [ "endedAt" ];
  Check.equal "the attempt that failed"
    (`Assoc
       ([
          ("attempt", `Int 1);
          ("holder", str r.held.holder.did);
          ("error", str error);
        ]
       @ extra))
    (without [ "endedAt" ] last);
  last_event w back "job:failed"
    ([
       ("attempt", `Int 1);
       ("holder", str r.held.holder.did);
       ("error", str error);
       ("willRetry", `Bool true);
     ]
    @ extra);
  let again = D.claimed r.held.holder [ D.filter_of r.held.job ] in
  Check.equal "the job claimed" (str r.held.id) (str again.id);
  Check.matching "the job, tried again"
    [ ("attempt", `Int 2); ("progress", `Assoc []); ("lastAttempt", last) ]
    again.job

let the_budget_spent w =
  let r = D.running w in
  ignore (D.fail r.held "first" : Yojson.Safe.t);
  let again = D.claimed r.held.holder [ D.marks "highlighting" ] in
  let ended = D.fail ~extra:(classed "transient") again "second, and last" in
  is_job "the job" "failed" ended;
  Check.matching "it"
    [
      ("error", str "second, and last");
      ("failureClass", str "transient");
      ("attempt", `Int 2);
      ("holder", str r.held.holder.did);
      ("made", annotations 0);
    ]
    ended;
  not_before "it ended no earlier than its last attempt began"
    (moment ended [ "completedAt" ])
    (moment again.job [ "startedAt" ]);
  last_event w ended "job:failed"
    [ ("attempt", `Int 2); ("willRetry", `Bool false) ];
  declined (D.claim r.held.holder [ D.marks "highlighting" ])

let failed_for_good failure_class w =
  let r = D.running ~job:(D.Mark [ motivation "assessing" ]) w in
  let error = "it cannot be done" in
  let ended = D.fail ~extra:(classed failure_class) r.held error in
  is_job "the job" "failed" ended;
  Check.matching "it"
    [ ("error", str error); ("failureClass", str failure_class) ]
    ended;
  Check.equal "the retries it has spent" (`Int 0)
    (Check.at ended [ "metadata"; "retryCount" ]);
  last_event w ended "job:failed" [ ("willRetry", `Bool false) ];
  declined (D.claim r.held.holder [ D.marks "assessing" ])

let failed_unclassed w =
  let r = D.running w in
  ignore (D.fail r.held "first" : Yojson.Safe.t);
  let again = D.claimed r.held.holder [ D.marks "highlighting" ] in
  lacks "the job, whose last failure nobody judged" (D.fail again "second")
    [ "failureClass" ]

let failed_after_a_stop w =
  let r = D.running w in
  let asker = D.person w "asker" in
  ignore (D.stopped asker r.held.id : Yojson.Safe.t);
  let ended =
    D.fail ~extra:(classed "transient") r.held "the model timed out"
  in
  is_job "the job" "failed" ended;
  Check.equal "who asked for it to stop" (str asker.did)
    (Check.at ended [ "cancelRequested"; "by" ]);
  last_event w ended "job:failed" [ ("willRetry", `Bool false) ]

let failed_once_made w =
  let r = D.running ~job:D.Yield w in
  let made = a_resource () in
  D.makes w r.held.id made;
  let ended =
    D.fail ~extra:(classed "transient") r.held "the program stopped"
  in
  is_job "the job" "failed" ended;
  Check.equal "what was made all the same" made (Check.at ended [ "made" ]);
  last_event w ended "job:failed" [ ("willRetry", `Bool false); ("made", made) ]

(* ── They let go of it ────────────────────────────────────────────── *)

let given_back w =
  let r = D.running w in
  D.makes w r.held.id (annotations 2);
  let back = D.release r.held in
  waits_again w r.held back;
  Check.equal "the retries it has spent" (`Int 0)
    (Check.at back [ "metadata"; "retryCount" ]);
  let last = Check.at back [ "lastAttempt" ] in
  is_time "when the attempt ended" last [ "endedAt" ];
  Check.equal "the attempt that was given back"
    (`Assoc [ ("attempt", `Int 1); ("holder", str r.held.holder.did) ])
    (without [ "endedAt" ] last);
  last_event w back "job:released"
    [ ("attempt", `Int 1); ("holder", str r.held.holder.did) ]

(* Given back more often than it may fail, and then it fails and is tried
   again. *)
let given_back_often w =
  let r = D.running w in
  let rec go (held : D.held) times =
    let back = D.release held in
    is_job "the job given back" "pending" back;
    let next =
      D.taken ~last_attempt:(last_attempt_of back) held.holder held.id
    in
    if times > 1 then go next (times - 1) else next
  in
  let held = go r.held 3 in
  Check.equal "the attempt after three" (`Int 4) (`Int held.attempt);
  let back = D.fail held "the model timed out" in
  is_job "the job that failed once" "pending" back;
  Check.equal "the retries it has spent" (`Int 1)
    (Check.at back [ "metadata"; "retryCount" ])

let given_back_after_a_stop w =
  let r = D.running ~job:linking w in
  let asker = D.person w "asker" in
  ignore (D.stopped asker r.held.id : Yojson.Safe.t);
  D.makes w r.held.id (annotations 5);
  let ended = D.release r.held in
  is_job "the job" "cancelled" ended;
  Check.matching "it"
    [
      ("attempt", `Int 1);
      ("holder", str r.held.holder.did);
      ("made", annotations 5);
    ]
    ended;
  Check.equal "who asked for the stop" (str asker.did)
    (Check.at ended [ "cancelRequested"; "by" ]);
  last_event w ended "job:cancelled"
    [
      ("requester", str r.creator.did);
      ("cancelRequestedBy", str asker.did);
      ("attempt", `Int 1);
      ("holder", str r.held.holder.did);
      ("made", annotations 5);
    ];
  declined (D.claim r.held.holder [ D.marks "linking" ])

let given_back_once_made w =
  let r = D.running ~job:D.Yield w in
  let made = a_resource () in
  D.makes w r.held.id made;
  let ended = D.release r.held in
  let row = D.error_row "given-back-once-made" in
  is_job "the job" "failed" ended;
  let failure_class =
    str
      (Xynolog_protocol.Tables.Dispatcher_messages.failure_class_value
         row.failure_class)
  in
  Check.matching "it"
    [
      ("error", str row.error); ("failureClass", failure_class); ("made", made);
    ]
    ended;
  last_event w ended "job:failed"
    [
      ("error", str row.error);
      ("failureClass", failure_class);
      ("willRetry", `Bool false);
      ("made", made);
    ];
  declined (D.claim r.held.holder [ D.yields ])

(* ── What it had finished ─────────────────────────────────────────── *)

(* A failure or a letting go, in the words of [say], of a job of which one unit
   was finished before: the next attempt has what both stated. *)
let merges_a_checkpoint say w =
  let r = D.running ~job:linking w in
  let person = cursor 9 10 5 4 1 and place = cursor 9 7 2 2 0 in
  D.checkpoint ~unit_cursors:[ ("Person", person) ] r.held [ "Person" ];
  D.pause ();
  ignore
    (say r.held
       [
         ("completedUnits", units [ "Place" ]);
         ( "unitCursors",
           `Assoc [ ("Place", place); ("Person", cursor 3 99 1 1 0) ] );
       ]
      : Yojson.Safe.t);
  let again = D.claimed (D.worker w "next") [ D.marks "linking" ] in
  Check.equal "the units that are finished"
    (units [ "Person"; "Place" ])
    (sorted (Check.at again.job [ "metadata"; "completedUnits" ]));
  Check.equal "how far each got"
    (`Assoc [ ("Person", person); ("Place", place) ])
    (Check.at again.job [ "metadata"; "unitCursors" ])

(* ── At the gateway ───────────────────────────────────────────────── *)

let at_the_door =
  let held members =
    [ ("jobId", str (Fresh.job_id ())); ("attempt", `Int 1) ] @ members
  in
  let completed result =
    held [ ("outcome", str "completed"); ("result", `Assoc result) ]
  in
  [
    ( "names no attempt",
      [ ("jobId", str (Fresh.job_id ())); ("outcome", str "completed") ] );
    ( "names an attempt before the first",
      [
        ("jobId", str (Fresh.job_id ()));
        ("attempt", `Int 0);
        ("outcome", str "completed");
      ] );
    ("states no outcome", held []);
    ("states an outcome that is none", held [ ("outcome", str "stopped") ]);
    ("says that it failed, and not why", held [ ("outcome", str "failed") ]);
    ( "says why it failed in no words",
      held [ ("outcome", str "failed"); ("error", str "") ] );
    ( "says that it is done, and what went wrong",
      held [ ("outcome", str "completed"); ("error", str "broken") ] );
    ( "counts by a motivation's own names",
      completed [ ("highlightsFound", `Int 4) ] );
    ( "states how many annotations it made, which the record says",
      completed [ ("found", `Int 4); ("persisted", `Int 4) ] );
    ( "names the resource it made, which the record says",
      completed
        [
          ("resourceId", str (D.resource_id ()));
          ("truncated", `Bool false);
          ("citations", `Int 0);
          ("citationsDropped", `Int 0);
        ] );
    ( "counts no errors, which is said by leaving it out",
      completed [ ("found", `Int 4); ("errors", `Int 0) ] );
    ( "declines, and says more",
      completed
        [ ("declined", `Bool true); ("reason", str "empty"); ("found", `Int 0) ]
    );
  ]

let refused_at_the_door members w =
  refused_at_door (D.person w "holder") "job:settle" (`Assoc members)

let tests implementations =
  with_dispatcher implementations "whose it is to end an attempt"
    [
      case "takes the end of an attempt from its holder alone"
        by_its_holder_alone;
      case "takes it for the attempt that is open, and for no other"
        for_the_open_attempt;
      case
        "changes nothing of a job that nobody holds, and refuses one the queue \
         does not have"
        of_a_job_nobody_holds;
      case "leaves a job that has ended as it ended" after_the_end;
    ]
  @ with_dispatcher implementations "an attempt that ends completed"
      ([
         case
           "ends the job, with what its holder says of the work, what the \
            record says was made, and the progress it had"
           completes;
         case "asks nothing more of whoever did it" says_nothing_of_it;
       ]
      @ List.map
          (fun (what, job, result) ->
            case
              (Printf.sprintf "keeps %s as they were said" what)
              (kept_as_said job result))
          results
      @ List.map
          (fun (what, job, result) ->
            case
              (Printf.sprintf "is refused with %s, and ends nothing" what)
              (another_kinds_result job result))
          of_another_kind
      @ [
          case
            "is refused with a result that the job has no room for, and ends \
             nothing"
            no_room_for_the_result;
        ])
  @ with_dispatcher implementations "an attempt that ends failed"
      ([
         ("a mark job", D.highlighting, None);
         ("a mark job, as transient", D.highlighting, Some "transient");
         ("a job that yields a resource", D.Yield, None);
         ("a job that yields a text", D.Text, None);
       ]
      |> List.map (fun (what, job, failure_class) ->
          case
            (Printf.sprintf
               "has %s tried once more: it waits again, says who failed and \
                why, and is given in the next attempt"
               what)
            (failed_once (job, failure_class))))
  @ with_dispatcher implementations "an attempt that fails for good"
      [
        case "ends a job whose retries are spent" the_budget_spent;
        case "ends one that cannot succeed a second time"
          (failed_for_good "deterministic");
        case "ends one whose answer the provider withholds"
          (failed_for_good "withheld");
        case "says no class of a failure that nobody judged" failed_unclassed;
        case "ends one that somebody asked to stop, though a retry is left"
          failed_after_a_stop;
        case "ends one whose resource is made, though a retry is left"
          failed_once_made;
      ]
  @ with_dispatcher implementations "an attempt that ends released"
      [
        case
          "has the job wait again, which spends no retry, and says who let go \
           of it"
          given_back;
        case "may end so any number of times" given_back_often;
        case
          "cancels a job that somebody asked to stop, whatever was made for it"
          given_back_after_a_stop;
        case
          "fails a job whose resource is made, in the dispatcher's own words, \
           and gives it to nobody again"
          given_back_once_made;
      ]
  @ with_dispatcher implementations "what an attempt had finished"
      [
        case "is kept when it fails, with what the failure states"
          (merges_a_checkpoint (fun held extra ->
               D.fail ~extra held "interrupted"));
        case "is kept when it is let go of, with what that states"
          (merges_a_checkpoint (fun held extra -> D.release ~extra held));
      ]
  @ with_dispatcher implementations "an end that is refused at the gateway"
      (List.map
         (fun (what, members) ->
           case
             (Printf.sprintf "is one that %s" what)
             (refused_at_the_door members))
         at_the_door)
