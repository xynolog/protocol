(* Asking for a job to be stopped (JOBS.md § job:cancel-requested,
   § Cancellation): the dispatcher cancels one that waits; one that somebody
   holds is theirs to let go of, and says who asked. *)

open Xynolog_conformance
open Support
open Case

let unknown w =
  refused "job:cancel-requested" "job-not-found"
    (D.stop (D.person w "asker") (Fresh.job_id ()))

let one_that_waits w =
  let creator = D.person w "creator" and asker = D.person w "asker" in
  let asked =
    D.asked_for ~resource_id:(D.resource_id ()) creator "mark"
      (`Assoc [ motivation "highlighting" ])
  in
  let job = D.stopped asker (D.id_of asked) in
  is_job "the job" "cancelled" job;
  Check.equal "who asked for it to stop" (str asker.did)
    (Check.at job [ "cancelRequested"; "by" ]);
  is_time "when they did" job [ "cancelRequested"; "at" ];
  is_time "when it ended" job [ "completedAt" ];
  List.iter
    (fun member -> lacks "the job, which nobody held" job [ member ])
    [ "attempt"; "holder"; "startedAt"; "progress" ];
  last_event w job "job:cancelled"
    [
      ("jobId", str (D.id_of asked));
      ("jobType", str "mark");
      ("requester", str creator.did);
      ("cancelRequestedBy", str asker.did);
    ];
  (match D.log_of w job with
  | [ (_, said) ] ->
      List.iter
        (fun member -> lacks "the job:cancelled" said [ member ])
        [ "attempt"; "holder" ]
  | _ -> failwith "the log has more than the cancellation");
  Check.equal "the job, as its status is answered" job
    (D.status_of creator (D.id_of asked));
  declined (D.claim (D.worker w "late") (D.every_job ()))

(* One asked of somebody by name, who turns it down. *)
let turned_down w =
  let creator = D.person w "creator" and named = D.person w "named" in
  let job_id =
    D.created ~asked_of:named.did ~resource_id:(D.resource_id ()) creator "mark"
      (`Assoc [ motivation "commenting" ])
  in
  let job = D.stopped named job_id in
  is_job "the job" "cancelled" job;
  last_event w job "job:cancelled"
    [ ("askedOf", str named.did); ("cancelRequestedBy", str named.did) ]

let one_that_is_held w =
  let r = D.running ~job:(D.Mark [ motivation "commenting" ]) w in
  let asker = D.person w "asker" in
  let job = D.stopped asker r.held.id in
  is_job "the job, which its holder has still" "running" job;
  Check.matching "it"
    [ ("attempt", `Int 1); ("holder", str r.held.holder.did) ]
    job;
  Check.equal "who asked for the stop" (str asker.did)
    (Check.at job [ "cancelRequested"; "by" ]);
  is_time "when they asked" job [ "cancelRequested"; "at" ];
  last_event w job "job:cancel-accepted"
    [
      ("attempt", `Int 1);
      ("holder", str r.held.holder.did);
      ("cancelRequestedBy", str asker.did);
    ];
  Check.equal "the job, as it is announced" job
    (D.announced w r.held.id "with the stop" (revision_is 3));
  D.report_progress r.held (D.percentage 80);
  Check.equal "its progress, which its holder still says" (D.percentage 80)
    (Check.at
       (D.announced w r.held.id "with its progress" (revision_is 4))
       [ "progress" ])

let done_all_the_same w =
  let r = D.running w in
  ignore (D.stopped r.creator r.held.id : Yojson.Safe.t);
  D.makes w r.held.id (annotations 3);
  let ended = D.complete ~result:counts r.held in
  is_job "the job" "complete" ended;
  Check.equal "who had asked for it to stop" (str r.creator.did)
    (Check.at ended [ "cancelRequested"; "by" ]);
  log_is w ended [ "job:assigned"; "job:cancel-accepted"; "job:completed" ]

let one_that_ended w =
  let completed = D.running w in
  let ended = D.complete ~result:counts completed.held in
  let failed = D.running w in
  let broken =
    D.fail
      ~extra:[ ("failureClass", str "deterministic") ]
      failed.held "it cannot be done"
  in
  List.iter
    (fun job ->
      let events = event_types w job in
      Check.equal "the job, which says how it ended" job
        (not_so "job:cancel-requested" (D.stop completed.creator (D.id_of job)));
      unchanged w completed.creator job;
      log_is w job events)
    [ ended; broken ]

let only_named w =
  let creator = D.person w "creator" in
  let target = mark creator [ motivation "highlighting" ] in
  let alike = mark creator [ motivation "highlighting" ] in
  let yielding = D.created creator "yield" (D.generation (D.resource_id ())) in
  is_job "the named job" "cancelled" (D.stopped creator target);
  Check.equal "the alike job's status" (str "pending")
    (str (D.status_now creator alike));
  Check.equal "the yield job's status" (str "pending")
    (str (D.status_now creator yielding))

let by_id_only w =
  let creator = D.person w "creator" in
  let waiting = mark creator [ motivation "highlighting" ] in
  List.iter
    (refused_at_door creator "job:cancel-requested")
    [ `Assoc []; `Assoc [ ("jobType", str "mark") ] ];
  D.pause ();
  Check.equal "the job's status" (str "pending")
    (str (D.status_now creator waiting))

let tests implementations =
  with_dispatcher implementations "job:cancel-requested"
    [
      case "refuses a job the queue does not have" unknown;
      case
        "cancels a job that waits, whoever asks, says who that was, and gives \
         it to nobody after"
        one_that_waits;
      case
        "cancels one asked of somebody by name, which is how they turn it down"
        turned_down;
      case
        "leaves a job that is held to its holder, who is told who asked, and \
         goes on saying how far they are"
        one_that_is_held;
      case "leaves it done when its holder was done by then" done_all_the_same;
      case "is not so of a job that has ended, and leaves it as it was"
        one_that_ended;
      case "stops the job it names and no other, of its type or of another"
        only_named;
      case
        "is refused at the gateway where it names no job: a stop is of one \
         job, by its id"
        by_id_only;
    ]
