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
  Check.equal "the job claimed, as it is announced" held (announced 2 "running");
  D.report_progress worker (D.ref_of held) (`Int 40);
  Check.equal "its progress"
    (`Assoc [ ("percentage", `Int 40) ])
    (Check.at (announced 3 "running") [ "progress" ]);
  D.fail worker (D.ref_of held) "the model timed out";
  Check.equal "how many times it was put back" (`Int 1)
    (Check.at (announced 4 "pending") [ "metadata"; "retryCount" ]);
  ignore (D.woken ~n:2 w job_id : Bus_stream.frame);
  let again = D.claimed worker [ D.marks "highlighting" ] in
  ignore (announced 5 "running" : Yojson.Safe.t);
  Check.that "the request to stop is accepted"
    (D.cancelled (D.cancel_request creator (named job_id)));
  Check.equal "who asked for it to stop" (str creator.did)
    (Check.at (announced 6 "running") [ "cancelRequestedBy" ]);
  let result = `Assoc [ ("found", `Int 2); ("persisted", `Int 2) ] in
  D.complete ~result worker (D.ref_of again);
  Check.equal "its result" result
    (Check.at (announced 7 "complete") [ "result" ])

let every_other_end w =
  let creator = D.person w "creator" in
  let failed = D.running ~job:D.Yield w in
  D.fail failed.worker failed.ref "the model refused";
  Check.equal "why it failed" (str "the model refused")
    (Check.at (announced w creator failed.ref.job_id 3 "failed") [ "error" ]);
  let waiting = mark creator [ motivation "commenting" ] in
  ignore (announced w creator waiting 1 "pending" : Yojson.Safe.t);
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request creator (named waiting)));
  Check.equal "who cancelled it" (str creator.did)
    (Check.at (announced w creator waiting 2 "cancelled") [ "cancelledBy" ]);
  let stopped = D.running w in
  D.cancel stopped.worker stopped.ref;
  ignore (announced w creator stopped.ref.job_id 3 "cancelled" : Yojson.Safe.t)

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
  let job_id = r.ref.job_id in
  ignore (announced w r.creator job_id 2 "running" : Yojson.Safe.t);
  D.checkpoint r.worker job_id [ "Person" ];
  ignore
    (D.until r.creator job_id "the checkpoint to be written" (revision_is 3)
      : Yojson.Safe.t);
  D.settle ();
  Check.that "the checkpoint is not announced"
    (not (List.exists (revision_is 3) (D.announcements w job_id)));
  D.report_progress r.worker r.ref (`Int 50);
  Check.equal "the units finished, as the next change is announced"
    (units [ "Person" ])
    (Check.at
       (announced w r.creator job_id 4 "running")
       [ "metadata"; "completedUnits" ])

let nothing_written w =
  let r = D.running w in
  let job_id = r.ref.job_id in
  let first = D.person w "first" and second = D.person w "second" in
  ignore (announced w r.creator job_id 2 "running" : Yojson.Safe.t);
  Check.that "the first request to stop is accepted"
    (D.cancelled (D.cancel_request first (named job_id)));
  ignore (announced w r.creator job_id 3 "running" : Yojson.Safe.t);
  Check.that "the second request to stop is accepted"
    (D.cancelled (D.cancel_request second (named job_id)));
  D.complete r.worker r.ref;
  ignore (announced w r.creator job_id 4 "complete" : Yojson.Safe.t);
  D.fail r.worker r.ref "too late";
  D.cancel r.worker r.ref;
  D.report_progress r.worker r.ref (`Int 99);
  D.settle ();
  Check.equal "the last revision announced" (`Int 4)
    (`Int
       (List.fold_left
          (fun last job -> max last (revision_of job))
          0 (D.announcements w job_id)));
  Check.that "the job is written no more"
    (revision_is 4 (D.status_of r.creator job_id))

(* The job ends while the gateway still refuses what was said of its progress,
   so what is sent again is the job as it stands by then. *)
let refused_first w =
  let r = D.running w in
  let job_id = r.ref.job_id in
  D.refusing_announcements w (fun refused ->
      D.report_progress r.worker r.ref (`Int 40);
      refused job_id "with its progress" (says (revision_is 3));
      D.complete r.worker r.ref;
      refused job_id "complete" (says (revision_is 4)));
  ignore (announced w r.creator job_id 4 "complete" : Yojson.Safe.t);
  Check.that "the progress it is past is not announced"
    (not (List.exists (revision_is 3) (D.announcements w job_id)))

let tests implementations =
  with_dispatcher implementations "job:announce"
    [
      case
        "announces each change of a job as its status is answered, one \
         revision after the last: admitted, claimed, its progress, put back, \
         claimed again, who asked for it to stop, and completed"
        every_change;
      case
        "announces a job that failed for good, one cancelled as it waited, and \
         one its worker stopped"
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
        "announces nothing where nothing is written: a second request to stop, \
         and a word from a worker whose job is over"
        nothing_written;
    ]
  (* The dispatcher sends again as it extends its leases, every quarter of the
     acknowledgement window. *)
  @ with_dispatcher implementations ~proxied:true
      ~timing:[ ("ackWaitMs", 1_000) ]
      "a job:announce the gateway refuses"
      [ case "is sent again, with the job as it stands by then" refused_first ]
