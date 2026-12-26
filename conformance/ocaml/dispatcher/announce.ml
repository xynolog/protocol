(* Announcements (JOBS.md § job:announce): how a job stands, told to everyone
   when each change of it is written, and [metadata.revision], which counts
   the writes and so says which of two copies of a job is the later. Two
   changes that come close together may be announced as one, so a case makes a
   change once it has heard of the one before. *)

open Xynolog_conformance
open Support
open Case

(* Wait until [job_id] is announced at [revision], in the state [word], and
   hold what is said of it to what its status is answered with. *)
let announced w reader job_id revision word =
  let what = Printf.sprintf "at revision %d" revision in
  let job = D.announced w job_id what (revision_is revision) in
  is_job ("the job announced " ^ what) word job;
  Check.equal
    ("the job announced " ^ what ^ ", as its status is answered")
    (D.status_of reader job_id)
    job;
  job

let every_change w =
  let creator = D.person w "creator" in
  let worker = D.worker w "announced" in
  let job_id = mark creator [ motivation "highlighting" ] in
  let announced = announced w creator job_id in
  Check.equal "who asked for the job" (str creator.did)
    (Check.at (announced 1 "pending") [ "metadata"; "userId" ]);
  let held = D.claimed worker [ D.marks "highlighting" ] in
  Check.equal "the job claimed, as it is announced" held.job
    (announced 2 "running");
  D.report_progress held (D.percentage 40);
  Check.equal "its progress"
    (`Assoc [ ("percentage", `Int 40) ])
    (Check.at (announced 3 "running") [ "progress" ]);
  ignore (D.fail held "the model timed out" : Yojson.Safe.t);
  Check.equal "how many times it was to be tried again" (`Int 1)
    (Check.at (announced 4 "pending") [ "metadata"; "retryCount" ]);
  let again = D.claimed worker [ D.marks "highlighting" ] in
  ignore (announced 5 "running" : Yojson.Safe.t);
  ignore (D.stopped creator job_id : Yojson.Safe.t);
  Check.equal "who asked for it to stop" (str creator.did)
    (Check.at (announced 6 "running") [ "cancelRequested"; "by" ]);
  ignore (D.complete ~result:counts again : Yojson.Safe.t);
  Check.equal "its result" counts
    (Check.at (announced 7 "complete") [ "result" ])

let every_other_end w =
  let creator = D.person w "creator" in
  let failed = D.running ~job:D.Yield w in
  ignore
    (D.fail
       ~extra:[ ("failureClass", str "withheld") ]
       failed.held "the model refused"
      : Yojson.Safe.t);
  Check.equal "why it failed" (str "the model refused")
    (Check.at (announced w creator failed.held.id 3 "failed") [ "error" ]);
  let waiting = mark creator [ motivation "commenting" ] in
  ignore (announced w creator waiting 1 "pending" : Yojson.Safe.t);
  ignore (D.stopped creator waiting : Yojson.Safe.t);
  Check.equal "who asked for it to stop" (str creator.did)
    (Check.at
       (announced w creator waiting 2 "cancelled")
       [ "cancelRequested"; "by" ]);
  let released = D.running w in
  ignore (D.release released.held : Yojson.Safe.t);
  Check.equal "who had it"
    (str released.held.holder.did)
    (Check.at
       (announced w creator released.held.id 3 "pending")
       [ "lastAttempt"; "holder" ]);
  let again = D.taken ~last_attempt:1 (D.person w "next") released.held.id in
  ignore (D.stopped creator again.id : Yojson.Safe.t);
  ignore (D.release again : Yojson.Safe.t);
  ignore (announced w creator again.id 6 "cancelled" : Yojson.Safe.t)

let yield_job w =
  let creator = D.person w "creator" in
  let source = D.resource_id () in
  let annotation_id, focus = annotation_on source in
  let job_id =
    D.created creator "yield"
      (D.generation source ~extra:[ ("context", D.context_of focus) ])
  in
  let job = announced w creator job_id 1 "pending" in
  Check.matching "its params"
    [ ("resourceId", str source); ("annotationId", str annotation_id) ]
    (Check.at job [ "params" ]);
  lacks "its params" job [ "params"; "context" ]

let checkpoint w =
  let r = D.running ~job:linking w in
  let job_id = r.held.id in
  ignore (announced w r.creator job_id 2 "running" : Yojson.Safe.t);
  D.checkpoint r.held [ "Person" ];
  ignore
    (D.until r.creator job_id "the checkpoint to be written" (revision_is 3)
      : Yojson.Safe.t);
  D.pause ();
  Check.that "the checkpoint is not announced"
    (not (List.exists (revision_is 3) (D.announcements w job_id)));
  D.report_progress r.held (D.percentage 50);
  Check.equal "the units finished, as the next change is announced"
    (units [ "Person" ])
    (Check.at
       (announced w r.creator job_id 4 "running")
       [ "metadata"; "completedUnits" ])

(* A request about a job the queue does not have: whoever follows one that was
   lost hears of it. *)
let of_no_job w =
  let c = D.person w "late" in
  List.iter
    (fun (operation, asks) ->
      let job_id = Fresh.job_id () in
      refused operation "job-not-found" (asks job_id);
      Run.eventually
        (Printf.sprintf "the queue to be heard to have no %s, after a %s" job_id
           operation) 10.0 (fun () ->
          if D.times_let_go w job_id > 0 then Some () else None))
    [
      ("job:take", D.take c);
      ("job:cancel-requested", D.stop c);
      ( "job:settle",
        fun id ->
          D.settle
            { holder = c; id; attempt = 1; job = `Null; context = None }
            "completed" [] );
    ]

(* The job ends while the gateway still refuses what was said of its progress,
   so what is sent again is the job as it stands by then. *)
let refused_first w =
  let r = D.running w in
  let job_id = r.held.id in
  D.refusing_announcements w (fun refused ->
      D.report_progress r.held (D.percentage 40);
      refused job_id "with its progress" (says (revision_is 3));
      ignore (D.complete r.held : Yojson.Safe.t);
      refused job_id "complete" (says (revision_is 4)));
  ignore (announced w r.creator job_id 4 "complete" : Yojson.Safe.t);
  Check.that "the progress it is past is not announced"
    (not (List.exists (revision_is 3) (D.announcements w job_id)))

let tests implementations =
  with_dispatcher implementations "job:announce"
    [
      case
        "announces each change of a job as its status is answered, one \
         revision after the last: admitted, claimed, its progress, to be tried \
         again, claimed again, who asked for it to stop, and completed"
        every_change;
      case
        "announces a job that failed for good, one cancelled as it waited, one \
         that was given back, and that one let go of after a stop"
        every_other_end;
      case
        "announces a yield job without its context, and with the annotation \
         that context focuses on"
        yield_job;
      case
        "announces no checkpoint, though each is a write: the next change \
         announced holds what it said"
        checkpoint;
      case
        "says that the queue has let go of a job that a request names and it \
         does not have"
        of_no_job;
    ]
  (* The dispatcher sends again as it extends its leases, every quarter of the
     acknowledgement window. *)
  @ with_dispatcher implementations ~proxied:true
      ~timing:[ ("ackWaitMs", 1_000) ]
      "a job:announce the gateway refuses"
      [ case "is sent again, with the job as it stands by then" refused_first ]
