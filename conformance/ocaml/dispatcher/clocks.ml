(* The dispatcher's clocks (JOBS.md § Periodic work, § job:report-progress),
   run fast: the document's timing shrinks each to a fraction of a
   second. *)

open Xynolog_conformance
open Support
open Case

let tick = 300
let stale = 1_500

let tick_wakes w =
  let job_id = mark (D.person w "creator") [ motivation "highlighting" ] in
  ignore (D.woken ~n:3 ~timeout:5.0 w job_id : Bus_stream.frame)

(* One wake-up of a kind is enough, for the job a claim of that kind is given:
   the one that was asked for first. *)
let one_of_each_kind w =
  let creator = D.person w "creator" in
  let first = mark creator [ motivation "highlighting" ] in
  let second = mark creator [ motivation "highlighting" ] in
  let other = mark creator [ motivation "commenting" ] in
  let text =
    D.created ~resource_id:(D.resource_id ()) creator "yield"
      (D.text_of_a_pdf ())
  in
  List.iter
    (fun job_id ->
      ignore (D.woken ~n:4 ~timeout:10.0 w job_id : Bus_stream.frame))
    [ first; other; text ];
  Check.equal "the times workers were woken for the second of a kind" (`Int 1)
    (`Int (List.length (D.wake_ups w second)))

(* The error and failure class the sweep concludes a job with. *)
let presumed_dead w =
  let presumed = D.error_row "presumed-dead" in
  ( str
      (Protocol.fill_template presumed.error
         [ ("minutes", D.shortest (D.timing w "staleRunningMs" /. 60.0)) ]),
    str
      (Xynolog_protocol.Tables.Dispatcher_messages.failure_class_value
         presumed.failure_class) )

(* Wait for the sweep's conclusion of [r]'s first attempt. *)
let swept w (r : D.running) job_type ~will_retry =
  let error, failure_class = presumed_dead w in
  concluded w r.ref.job_id
    [
      ("jobId", str r.ref.job_id);
      ("jobType", str job_type);
      ("resourceId", Check.at r.job [ "params"; "resourceId" ]);
      ("outcome", str "failed");
      ("requester", str r.creator.did);
      ("attempt", `Int 1);
      ("error", error);
      ("failureClass", failure_class);
      ("willRetry", `Bool will_retry);
    ]

let silent_requeued (job, job_type, filter) w =
  let r = D.running ~job w in
  let woken = List.length (D.wake_ups w r.ref.job_id) in
  let status =
    D.until_status ~timeout:10.0 r.creator r.ref.job_id
      "the sweep to re-queue the job" "pending"
  in
  swept w r job_type ~will_retry:true;
  Check.equal "the job announced" status
    (D.announced w r.ref.job_id "re-queued" (revision_is 3));
  ignore (D.woken ~n:(woken + 1) w r.ref.job_id : Bus_stream.frame);
  let retried = D.claimed r.worker [ filter ] in
  Check.equal "the retry's count" (`Int 1)
    (Check.at retried [ "metadata"; "retryCount" ]);
  D.complete r.worker (D.ref_of retried)

let silent_failed w =
  let r = D.running ~job:D.Yield w in
  let status =
    D.until_status ~timeout:10.0 r.creator r.ref.job_id
      "the sweep to fail the job" "failed"
  in
  let error, failure_class = presumed_dead w in
  Check.equal "the job's error" error (Check.at status [ "error" ]);
  Check.equal "the job's failure class" failure_class
    (Check.at status [ "failureClass" ]);
  swept w r "yield" ~will_retry:false;
  Check.equal "the job announced" status
    (D.announced w r.ref.job_id "failed" (revision_is 3))

(* A request to stop is no sign that the worker lives. It is asked for well
   inside the stale window, and the job is swept before a window has passed
   since: a dispatcher that took the request for a sign would wait one out.
   The sweep ages a job by a time of day it stored, so this reads the clock
   that tells it, and not the steady one. *)
let request_keeps_nothing w =
  let r = D.running ~job:D.Yield w in
  D.settle ~seconds:1.0 ();
  let asked = Run.now () in
  Check.that "the request is accepted"
    (D.cancelled
       (D.cancel_request r.creator (`Assoc [ ("jobId", str r.ref.job_id) ])));
  swept w r "yield" ~will_retry:false;
  let waited = 1000.0 *. (Run.now () -. asked) in
  Check.that
    (Printf.sprintf "the sweep came %.0f ms after the request, under %d" waited
       stale)
    (waited < float_of_int stale)

(* Keep [r]'s worker signalling with [signal] every 400 ms for twice the
   stale window: the job stays running. *)
let kept_alive w (r : D.running) signal =
  let rec go elapsed =
    if elapsed < 2 * stale then (
      signal elapsed;
      D.settle ~seconds:0.4 ();
      go (elapsed + 400))
  in
  go 0;
  Check.equal "the job's status" (str "running")
    (Check.at (D.status_of r.creator r.ref.job_id) [ "status" ]);
  D.complete r.worker r.ref

let progress_keeps w =
  let r = D.running w in
  kept_alive w r (fun elapsed ->
      D.report_progress r.worker r.ref
        (`Float (Float.min 99.0 (float_of_int elapsed /. 40.0))))

let checkpoints_keep w =
  let r = D.running ~job:linking w in
  kept_alive w r (fun elapsed ->
      D.checkpoint r.worker r.ref.job_id [ Printf.sprintf "unit-%d" elapsed ])

let requeue_keeps_checkpoint w =
  let r = D.running ~job:linking w in
  let ended = cursor 9 5 4 4 0 and partway = cursor 2 5 3 2 1 in
  D.checkpoint
    ~unit_cursors:[ ("Person", ended); ("Place", partway) ]
    r.worker r.ref.job_id [ "Person" ];
  ignore
    (D.until_status ~timeout:10.0 r.creator r.ref.job_id
       "the sweep to re-queue the job" "pending"
      : Yojson.Safe.t);
  let retried = D.claimed r.worker [ D.marks "linking" ] in
  Check.equal "the retry's finished units"
    (`List [ str "Person" ])
    (Check.at retried [ "metadata"; "completedUnits" ]);
  Check.equal "the retry's cursors"
    (`Assoc [ ("Person", ended); ("Place", partway) ])
    (Check.at retried [ "metadata"; "unitCursors" ]);
  D.complete r.worker (D.ref_of retried)

let is_unknown reader job_id =
  member_is
    ("the refusal of " ^ job_id ^ "'s status")
    (Some (str (D.refusal_text "job-not-found")))
    (D.message_of (D.status reader job_id))

(* Wait until the queue is heard to let go of [job_id], which it then answers
   for as for a job it never had. *)
let let_go w reader job_id =
  Run.eventually (job_id ^ " to be let go of") 10.0 (fun () ->
      if D.times_let_go w job_id > 0 then Some () else None);
  is_unknown reader job_id

let stop c job_id =
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request c (named job_id)))

(* Two jobs for one resource's text, of which the last asked for has ended and
   the first has not. The queue keeps the last past the window, and so gives out
   a mark job, which would wait for the first if that were all it knew of. Both
   go once the first has ended as well. *)
let ended_beside_an_earlier w =
  let resource_id = D.resource_id () in
  let creator = D.person w "creator" in
  let worker = D.worker w "reader" in
  let taken checksum =
    let job_id =
      D.created ~resource_id creator "yield" (D.text_of_a_pdf ~checksum ())
    in
    let job = D.claimed worker [ D.texts "application/pdf" ] in
    Check.equal "the text's job claimed" (str job_id) (str (D.id_of job));
    D.ref_of job
  in
  let first = taken (String.make 64 'd') in
  let last = taken (String.make 64 'e') in
  let completes ref =
    D.complete worker ref ~result:(`Assoc [ ("anchoredText", str "added") ])
  in
  completes last;
  D.settle ~seconds:2.5 ();
  Check.equal "the status of the job asked for last" (str "complete")
    (Check.at (D.status_of creator last.job_id) [ "status" ]);
  let job_id = mark ~resource_id creator [ motivation "highlighting" ] in
  Check.equal "the job claimed" (str job_id)
    (str (D.id_of (D.claimed (D.worker w "marker") [ D.marks "highlighting" ])));
  completes first;
  List.iter (let_go w creator) [ first.job_id; last.job_id ]

let retention w =
  let creator = D.person w "creator" in
  let completed = D.running w in
  D.complete
    ~result:(`Assoc [ ("found", `Int 0); ("persisted", `Int 0) ])
    completed.worker completed.ref;
  let failed = D.running ~job:D.Yield w in
  D.fail failed.worker failed.ref "broken";
  let cancelled = mark creator [ motivation "commenting" ] in
  stop creator cancelled;
  let running = D.running ~job:(D.Mark [ motivation "assessing" ]) w in
  let pending = mark creator [ motivation "commenting" ] in
  let ended = [ completed.ref.job_id; failed.ref.job_id; cancelled ] in
  List.iter (let_go w creator) ended;
  (* A record still there would be let go of again at each pass. *)
  D.settle ~seconds:1.0 ();
  let heard times job_id =
    Check.equal
      ("the times the queue let go of " ^ job_id)
      (`Int times)
      (`Int (D.times_let_go w job_id))
  in
  List.iter (heard 1) ended;
  List.iter (heard 0) [ running.ref.job_id; pending ];
  Check.equal "the running job's status" (str "running")
    (Check.at (D.status_of creator running.ref.job_id) [ "status" ]);
  Check.equal "the pending job's status" (str "pending")
    (Check.at (D.status_of creator pending) [ "status" ])

(* The place is read while its job is open, and used once that job is gone. *)
let place_outlives_its_job w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let listed ?after () = D.listed ~resource_id ?after creator ~limit:1 in
  let asked =
    List.init 2 (fun _ -> mark ~resource_id creator [ motivation "commenting" ])
  in
  let first = listed () in
  let given = List.map D.id_of (Check.list first [ "jobs" ]) in
  List.iter
    (fun job_id ->
      stop creator job_id;
      let_go w creator job_id)
    given;
  let rest = List.filter (fun job_id -> not (List.mem job_id given)) asked in
  Check.equal "the page after it"
    (page (List.map (D.status_of creator) rest) ~total:1 ~limit:1)
    (listed ~after:(Check.at first [ "next" ]) ())

(* No pass comes within the case, so the record is still in the bucket. *)
let past_the_window w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let ended = mark ~resource_id creator [ motivation "commenting" ] in
  let waiting = mark ~resource_id creator [ motivation "commenting" ] in
  stop creator ended;
  Run.eventually (ended ^ " to be kept no longer") 10.0 (fun () ->
      if (D.status creator ended).ok then None else Some ());
  is_unknown creator ended;
  Check.equal "the jobs listed"
    (page [ D.status_of creator waiting ] ~total:1 ~limit:200)
    (D.listed ~resource_id creator ~limit:200)

let let_go_again w =
  let creator = D.person w "creator" in
  let job_id = mark creator [ motivation "commenting" ] in
  D.refusing_announcements w (fun refused ->
      stop creator job_id;
      refused job_id "let go of" lets_go);
  let_go w creator job_id

(* The gateway has the end before it, unanswered, for longer than the window
   and several passes. *)
let let_go_last w =
  let creator = D.person w "creator" in
  let job_id = mark creator [ motivation "commenting" ] in
  ignore
    (D.announced w job_id "as it was asked for" (revision_is 1) : Yojson.Safe.t);
  D.holding_announcements w (fun sent ->
      stop creator job_id;
      ignore (sent job_id : Yojson.Safe.t list);
      D.settle ~seconds:2.5 ();
      is_unknown creator job_id;
      Check.that "nothing says yet that the queue has let go of the job"
        (not (List.exists lets_go (sent job_id))));
  let_go w creator job_id

(* A record that is no JobRecord, as an earlier dispatcher may have left one. *)
let unreadable_record = `Assoc [ ("status", str "complete") ]

(* Leave one in the queue's bucket, under a fresh id. *)
let unreadable w =
  let id = Fresh.job_id () in
  store w id unreadable_record;
  id

let is_unreadable creator id =
  let answer = D.status creator id in
  let why = "job " ^ id ^ "'s record: " in
  Check.that
    (Printf.sprintf "%s is refused as %S and why"
       (Check.shown answer.payload)
       why)
    (match D.message_of answer with
    | Some (`String message) -> String.starts_with ~prefix:why message
    | _ -> false)

(* The gateway takes no announcement of the first at any pass, since what it
   is stored under is no job's id: it must not keep the pass from the next. *)
let unreadable_let_go w =
  store w "0.none" unreadable_record;
  let_go w (D.person w "creator") (unreadable w)

(* Several sweeps pass before it looks again. *)
let kept_inside w =
  let finished = D.running w in
  D.complete
    ~result:(`Assoc [ ("found", `Int 0); ("persisted", `Int 0) ])
    finished.worker finished.ref;
  let id = unreadable w in
  ignore
    (D.until_status finished.creator finished.ref.job_id "the job to complete"
       "complete"
      : Yojson.Safe.t);
  D.settle ~seconds:1.5 ();
  Check.equal "the finished job's status" (str "complete")
    (str (D.status_now finished.creator finished.ref.job_id));
  is_unreadable finished.creator id

let progress_is what percentage job =
  Check.equal what (`Int percentage) (Check.at job [ "progress"; "percentage" ])

(* The job's revision counts its writes, so the third report is the second
   written only if the one between them never is. *)
let latest_kept w =
  let r = D.running w in
  let job_id = r.ref.job_id in
  let written revision percentage =
    progress_is
      (Printf.sprintf "the progress at revision %d" revision)
      percentage
      (D.announced w job_id "with its progress" (revision_is revision))
  in
  let report percentage = D.report_progress r.worker r.ref (`Int percentage) in
  report 10;
  written 3 10;
  report 20;
  D.settle ();
  report 30;
  D.settle ();
  progress_is "the progress while two reports wait" 10
    (D.status_of r.creator job_id);
  written 4 30;
  D.complete r.worker r.ref

let waiting_dropped w =
  let r = D.running w in
  let job_id = r.ref.job_id in
  D.report_progress r.worker r.ref (`Int 10);
  ignore
    (D.announced w job_id "with its progress" (revision_is 3) : Yojson.Safe.t);
  D.report_progress r.worker r.ref (`Int 90);
  D.settle ();
  D.fail r.worker r.ref "the model timed out";
  ignore (D.announced w job_id "put back" (revision_is 4) : Yojson.Safe.t);
  let again = D.claimed r.worker [ D.marks "highlighting" ] in
  D.settle ~seconds:(D.timing w "progressWriteIntervalMs") ();
  Check.equal "the next attempt, still as it was claimed" again
    (D.status_of r.creator job_id);
  D.complete r.worker (D.ref_of again)

let tests implementations =
  with_dispatcher implementations
    ~timing:
      [
        ("tickMs", tick);
        ("staleRunningMs", stale);
        ("progressWriteIntervalMs", 100);
      ]
    "the wake-up tick and the dead-worker sweep"
    [
      case "wakes workers for an unclaimed pending job again at every tick"
        tick_wakes;
      case "wakes workers at a tick for one job of each kind that waits"
        one_of_each_kind;
      case
        "re-queues a job whose worker went silent, when its budget allows: \
         concluded as retried, announced, workers woken for it again, and \
         claimed with one retry counted"
        (silent_requeued
           (D.Mark [ motivation "commenting" ], "mark", D.marks "commenting"));
      case "re-queues a job that yields a text when its worker went silent"
        (silent_requeued (D.Text, "yield", D.texts "application/pdf"));
      case
        "fails a silent job with no budget left, saying its worker is presumed \
         dead, classes it transient, concludes it as not retried, and \
         announces it"
        silent_failed;
      case
        "sweeps a silent job on time though its cancellation is asked for \
         meanwhile"
        request_keeps_nothing;
      case "leaves alone a job whose worker keeps reporting progress"
        progress_keeps;
      case "leaves alone a job whose worker keeps checkpointing"
        checkpoints_keep;
      case "keeps the checkpoint of a job it re-queues" requeue_keeps_checkpoint;
    ]
  @ with_dispatcher implementations
      ~timing:[ ("retentionMs", 1_000); ("retentionSweepMs", 300) ]
      "retention"
      [
        case
          "lets go of finished jobs past the window, saying so of each once, \
           and keeps pending and running ones"
          retention;
        case
          "keeps a finished job for a text while one asked for before it is \
           open, and lets go of both once that has finished"
          ended_beside_an_earlier;
        case "goes on listing from a place whose job it has let go of since"
          place_outlives_its_job;
        case
          "lets go of a record it cannot read once its last write is past the \
           window"
          unreadable_let_go;
      ]
  @ with_dispatcher implementations
      ~timing:[ ("retentionMs", 1_000) ]
      "retention, between passes"
      [
        case
          "neither lists nor knows a job past the window, though its record is \
           still there"
          past_the_window;
      ]
  @ with_dispatcher implementations ~proxied:true
      ~timing:[ ("retentionMs", 1_000); ("retentionSweepMs", 300) ]
      "retention, its announcements not taken"
      [
        case "lets go of the job again at the next pass" let_go_again;
        case
          "says that it has let go of the job once every other announcement of \
           it is answered, and not before"
          let_go_last;
      ]
  @ with_dispatcher implementations
      ~timing:[ ("retentionSweepMs", 300) ]
      "retention, inside the window"
      [ case "keeps a finished job, and a record it cannot read" kept_inside ]
  @ with_dispatcher implementations
      ~timing:[ ("progressWriteIntervalMs", 3_000) ]
      "how often progress is written"
      [
        case
          "writes the first report at once and, of those that come too soon \
           after it, the last, when the interval has passed"
          latest_kept;
        case
          "drops a report still waiting when its attempt ends, and does not \
           write it on the next"
          waiting_dropped;
      ]
