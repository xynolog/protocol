(* The dispatcher's clocks (JOBS.md § Periodic work, § job:report-progress),
   run fast: the document's timing shrinks each to a second or so. None of them
   takes a job from its holder. *)

open Xynolog_conformance
open Support
open Case

let is_unknown reader job_id =
  refused "job:status-requested" "job-not-found" (D.status reader job_id)

(* Wait until the queue is heard to let go of [job_id], which it then answers
   for as for a job it never had. *)
let let_go w reader job_id =
  Run.eventually (job_id ^ " to be let go of") 10.0 (fun () ->
      if D.times_let_go w job_id > 0 then Some () else None);
  is_unknown reader job_id

let stop c job_id = ignore (D.stopped c job_id : Yojson.Safe.t)

(* Two jobs for one resource's text, of which the last asked for has ended and
   the first has not. The queue keeps the last past the window, and so gives out
   a mark job, which would wait for the first if that were all it knew of. Both
   go once the first has ended as well. *)
let ended_beside_an_earlier w =
  let resource_id = D.resource_id () in
  let creator = D.person w "creator" in
  let worker = D.worker w "reader" in
  let claimed () =
    let job_id = D.created ~resource_id creator "yield" (D.text_of_a_pdf ()) in
    let held = D.claimed worker [ D.texts "application/pdf" ] in
    Check.equal "the text's job claimed" (str job_id) (str held.id);
    held
  in
  let first = claimed () in
  let last = claimed () in
  let completes held = ignore (D.complete held ~result:added : Yojson.Safe.t) in
  completes last;
  D.pause ~seconds:2.5 ();
  is_job "the job asked for last" "complete" (D.status_of creator last.id);
  let job_id = mark ~resource_id creator [ motivation "highlighting" ] in
  Check.equal "the job claimed" (str job_id)
    (str (D.claimed (D.worker w "marker") [ D.marks "highlighting" ]).id);
  completes first;
  List.iter (let_go w creator) [ first.id; last.id ]

let retention w =
  let creator = D.person w "creator" in
  let completed = D.running w in
  ignore (D.complete ~result:counts completed.held : Yojson.Safe.t);
  let failed = D.running ~job:D.Yield w in
  ignore
    (D.fail
       ~extra:[ ("failureClass", str "deterministic") ]
       failed.held "broken"
      : Yojson.Safe.t);
  let cancelled = mark creator [ motivation "commenting" ] in
  stop creator cancelled;
  let running = D.running ~job:(D.Mark [ motivation "assessing" ]) w in
  let pending = mark creator [ motivation "commenting" ] in
  let ended = [ completed.held.id; failed.held.id; cancelled ] in
  List.iter (let_go w creator) ended;
  (* A record still there would be let go of again at each pass. *)
  D.pause ~seconds:1.0 ();
  let heard times job_id =
    Check.equal
      ("the times the queue let go of " ^ job_id)
      (`Int times)
      (`Int (D.times_let_go w job_id))
  in
  List.iter (heard 1) ended;
  List.iter (heard 0) [ running.held.id; pending ];
  Check.equal "the job that is held, as its holder was given it"
    running.held.job
    (D.status_of creator running.held.id);
  is_job "the job that waits" "pending" (D.status_of creator pending)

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
      D.pause ~seconds:2.5 ();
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

(* Several passes are made before it looks again. *)
let kept_inside w =
  let r = D.running w in
  let ended = D.complete ~result:counts r.held in
  let id = unreadable w in
  D.pause ~seconds:1.5 ();
  Check.equal "the job that has ended" ended (D.status_of r.creator r.held.id);
  is_unreadable r.creator id

let progress_is what percentage job =
  Check.equal what (`Int percentage) (Check.at job [ "progress"; "percentage" ])

(* The job at this [revision], which counts its writes: its progress is written
   first at the third. *)
let written w (r : D.running) revision =
  D.announced w r.held.id "with its progress" (revision_is revision)

(* The third report is the second written only if the one between them never
   is. *)
let latest_kept w =
  let r = D.running w in
  let report percentage = D.report_progress r.held (D.percentage percentage) in
  report 10;
  progress_is "the first progress written" 10 (written w r 3);
  report 20;
  D.pause ();
  report 30;
  D.pause ();
  progress_is "the progress while two reports wait" 10
    (D.status_of r.creator r.held.id);
  progress_is "the second progress written" 30 (written w r 4)

(* A job with a report recorded, and one that waits for its turn. *)
let one_waits w =
  let r = D.running w in
  D.report_progress r.held (D.percentage 10);
  ignore (written w r 3 : Yojson.Safe.t);
  D.report_progress r.held (D.percentage 90);
  r

(* The one that waits is still there when a report that no job has room for has
   come after it. *)
let too_large_replaces_none w =
  let r = one_waits w in
  D.report_progress r.held (too_large 95);
  progress_is "the progress once the interval has passed" 90 (written w r 4)

(* A report that no job has room for comes once another could be written, and is
   not: the next is written without waiting for it. *)
let too_large_delays_none w =
  let r = D.running w in
  D.report_progress r.held (D.percentage 10);
  ignore (written w r 3 : Yojson.Safe.t);
  let interval = D.timing w "progressWriteIntervalMs" in
  D.pause ~seconds:(interval +. 0.5) ();
  let began = Run.steady () in
  D.report_progress r.held (too_large 20);
  D.report_progress r.held (D.percentage 30);
  progress_is "the progress of the next report" 30 (written w r 4);
  let took = Run.steady () -. began in
  Check.that
    (Printf.sprintf "it was written at once, and not %.1f s later" took)
    (took < interval)

let recorded_with_the_end w =
  let r = one_waits w in
  let ended = D.complete r.held in
  progress_is "the progress of the job that is done" 90 ended;
  Check.that "both are one write of the job" (revision_is 4 ended)

let not_on_the_next w =
  let r = one_waits w in
  ignore (D.fail r.held "the model timed out" : Yojson.Safe.t);
  let again = D.claimed r.held.holder [ D.marks "highlighting" ] in
  Check.equal "the progress of the next attempt" (`Assoc [])
    (Check.at again.job [ "progress" ]);
  D.pause ~seconds:(D.timing w "progressWriteIntervalMs") ();
  Check.equal "the next attempt, still as it was claimed" again.job
    (D.status_of r.creator r.held.id)

let tests implementations =
  with_dispatcher implementations
    ~timing:[ ("retentionMs", 1_000); ("retentionSweepMs", 300) ]
    "retention"
    [
      case
        "lets go of jobs past the window once they have ended, saying so of \
         each once, and keeps one that waits and one that is held"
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
          "keeps a report that waits when one comes that the job has no room \
           for"
          too_large_replaces_none;
        case
          "writes a report at once that comes after one the job has no room for"
          too_large_delays_none;
        case "records a report that waits with the end of its attempt"
          recorded_with_the_end;
        case "writes no attempt's report on the next" not_on_the_next;
      ]
