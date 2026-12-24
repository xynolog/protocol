(* The dispatcher's clocks (JOBS.md § Periodic work, § job:report-progress),
   run fast: the document's timing shrinks each to a fraction of a
   second. *)

open Xynolog_conformance
open Support
open Case

let tick = 300
let stale = 1_500

let tick_announces w =
  let job_id = mark (D.person w "creator") [ motivation "highlighting" ] in
  ignore (D.announced ~n:3 ~timeout:5.0 w job_id : Bus_stream.frame)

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

let silent_requeued w =
  let r = D.running ~job:(D.Mark [ motivation "commenting" ]) w in
  let announced = List.length (D.announcements w r.ref.job_id) in
  ignore
    (D.until_status ~timeout:10.0 r.creator r.ref.job_id
       "the sweep to re-queue the job" "pending"
      : Yojson.Safe.t);
  swept w r "mark" ~will_retry:true;
  ignore (D.announced ~n:(announced + 1) w r.ref.job_id : Bus_stream.frame);
  let retried = D.claimed r.worker [ D.marks "commenting" ] in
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
  swept w r "yield" ~will_retry:false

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

let retention w =
  let creator = D.person w "creator" in
  let completed = D.running w in
  D.complete
    ~result:(`Assoc [ ("found", `Int 0); ("persisted", `Int 0) ])
    completed.worker completed.ref;
  let failed = D.running ~job:D.Yield w in
  D.fail failed.worker failed.ref "broken";

  let cancelled = mark creator [ motivation "commenting" ] in
  ignore
    (D.cancel_request creator (`Assoc [ ("jobId", str cancelled) ]) : D.answer);
  let running = D.running ~job:(D.Mark [ motivation "assessing" ]) w in
  let pending = mark creator [ motivation "commenting" ] in
  List.iter
    (fun job_id ->
      Run.eventually (job_id ^ " to be deleted") 10.0 (fun () ->
          if
            D.message_of (D.status creator job_id)
            = Some (str (D.refusal_text "job-not-found"))
          then Some ()
          else None))
    [ completed.ref.job_id; failed.ref.job_id; cancelled ];
  Check.equal "the running job's status" (str "running")
    (Check.at (D.status_of creator running.ref.job_id) [ "status" ]);
  Check.equal "the pending job's status" (str "pending")
    (Check.at (D.status_of creator pending) [ "status" ])

(* Put a record that is no JobRecord in the queue's bucket, under a fresh id,
   as an earlier dispatcher may have left one. *)
let unreadable (w : D.t) =
  let id = Fresh.job_id () in
  let bucket = (Protocol.tables ()).jobs_storage.bucket.name in
  let broker = Nats.connect w.broker.port in
  ignore
    (Nats.accepted broker
       (Printf.sprintf "$KV.%s.%s" bucket id)
       (`Assoc [ ("status", str "complete") ])
      : Yojson.Safe.t);
  broker.close ();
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

let unreadable_deleted w =
  let creator = D.person w "creator" in
  let id = unreadable w in
  is_unreadable creator id;
  Run.eventually (id ^ " to be deleted") 10.0 (fun () ->
      if
        D.message_of (D.status creator id)
        = Some (str (D.refusal_text "job-not-found"))
      then Some ()
      else None)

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

let throttle w =
  let r = D.running w in
  let percentage () =
    Protocol.at
      (D.status_of r.creator r.ref.job_id)
      [ "progress"; "percentage" ]
  in
  let polled n =
    Run.eventually (Printf.sprintf "the progress to show %d" n) 1.0 (fun () ->
        match percentage () with
        | Some (`Int p) when p = n -> Some ()
        | Some (`Float p) when p = float_of_int n -> Some ()
        | _ -> None)
  in
  D.report_progress r.worker r.ref (`Int 10);
  polled 10;
  D.report_progress r.worker r.ref (`Int 20);
  D.settle ();
  member_is "the progress written" (Some (`Int 10)) (percentage ());
  D.settle ~seconds:(D.timing w "progressWriteIntervalMs") ();
  D.report_progress r.worker r.ref (`Int 30);
  polled 30

let tests implementations =
  with_dispatcher implementations
    ~timing:
      [
        ("tickMs", tick);
        ("staleRunningMs", stale);
        ("progressWriteIntervalMs", 100);
      ]
    "the re-announce tick and the dead-worker sweep"
    [
      case "announces an unclaimed pending job again at every tick"
        tick_announces;
      case
        "re-queues a job whose worker went silent, when its budget allows: \
         concluded as retried, announced again, and claimed with one retry \
         counted"
        silent_requeued;
      case
        "fails a silent job with no budget left, saying its worker is presumed \
         dead, classes it transient, and concludes it as not retried"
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
          "deletes finished jobs past the window, and keeps pending and \
           running ones"
          retention;
        case
          "deletes a record it cannot read once its last write is past the \
           window"
          unreadable_deleted;
      ]
  @ with_dispatcher implementations
      ~timing:[ ("retentionSweepMs", 300) ]
      "retention, inside the window"
      [ case "keeps a finished job, and a record it cannot read" kept_inside ]
  @ with_dispatcher implementations
      ~timing:[ ("progressWriteIntervalMs", 2_000) ]
      "the progress throttle"
      [
        case
          "drops a report arriving inside the window after the last one \
           written, and writes the next one outside it"
          throttle;
      ]
