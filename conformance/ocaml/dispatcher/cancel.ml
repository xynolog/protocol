(* Cancellation (JOBS.md § job:cancel-requested, § job:cancel,
   § job:conclude, § Cancellation): the dispatcher cancels the pending job a
   request names; a running job is its worker's to stop, which it confirms
   with job:cancel. The record keeps who asked, and says nothing where nobody
   did; either way the cancellation is announced. *)

open Xynolog_conformance
open Support
open Case

let named job_id = `Assoc [ ("jobId", str job_id) ]

let unknown w =
  let answer =
    D.cancel_request (D.person w "canceller") (named (Fresh.job_id ()))
  in
  Check.equal "the reply's channel" (str "job:cancel-ok") (str answer.channel);
  Check.that "it answers false" (not (D.cancelled answer))

(* A mark job's cancellation, announced: who created it and who asked. *)
let cancellation job_id resource_id (creator : D.client) by =
  [
    ("jobId", str job_id);
    ("jobType", str "mark");
    ("resourceId", str resource_id);
    ("outcome", str "cancelled");
    ("requester", str creator.did);
    ("cancelledBy", str by);
  ]

let pending w =
  let creator = D.person w "creator" in
  let canceller = D.person w "canceller" in
  let resource_id = D.resource_id () in
  let job_id = mark ~resource_id creator [ motivation "highlighting" ] in
  Check.that "it answers true"
    (D.cancelled (D.cancel_request canceller (named job_id)));
  concluded w job_id (cancellation job_id resource_id creator canceller.did);
  let status = D.status_of creator job_id in
  Check.equal "the job's status" (str "cancelled") (str (D.status_word status));
  Check.equal "who cancelled it" (str canceller.did)
    (Check.at status [ "cancelledBy" ]);
  has "the status" status [ "completedAt" ];
  lacks "the status" status [ "startedAt" ];
  declined "a later claim's code" (D.claim (D.worker w "late") (D.every_job ()))

let running w =
  let r = D.running ~job:(D.Mark [ motivation "commenting" ]) w in
  let first = D.person w "first" and second = D.person w "second" in
  Check.that "it answers true"
    (D.cancelled (D.cancel_request first (named r.ref.job_id)));
  Check.that "it answers a second request true"
    (D.cancelled (D.cancel_request second (named r.ref.job_id)));
  unconcluded w r.ref.job_id;
  let status = D.status_of r.creator r.ref.job_id in
  Check.equal "the job's status" (str "running") (str (D.status_word status));
  Check.equal "who asked first" (str first.did)
    (Check.at status [ "cancelRequestedBy" ])

let finished w =
  let r = D.running w in
  D.complete
    ~result:(`Assoc [ ("found", `Int 0); ("persisted", `Int 0) ])
    r.worker r.ref;
  ignore
    (D.until_status r.creator r.ref.job_id "the job to complete" "complete"
      : Yojson.Safe.t);
  Check.that "it answers false"
    (not (D.cancelled (D.cancel_request r.creator (named r.ref.job_id))));
  unconcluded w r.ref.job_id;
  let status = D.status_of r.creator r.ref.job_id in
  Check.equal "the job's status" (str "complete") (str (D.status_word status));
  lacks "the status" status [ "cancelledBy" ]

let only_named w =
  let creator = D.person w "creator" in
  let target = mark creator [ motivation "highlighting" ] in
  let alike = mark creator [ motivation "highlighting" ] in
  let yielding = D.created creator "yield" (D.generation (D.resource_id ())) in
  Check.that "it answers true"
    (D.cancelled (D.cancel_request creator (named target)));
  Check.equal "the named job's status" (str "cancelled")
    (str (D.status_now creator target));
  Check.equal "the alike job's status" (str "pending")
    (str (D.status_now creator alike));
  Check.equal "the yield job's status" (str "pending")
    (str (D.status_now creator yielding))

let by_id_only w =
  let creator = D.person w "creator" in
  let pending = mark creator [ motivation "highlighting" ] in
  List.iter
    (fun payload ->
      let reply = D.offered creator "job:cancel-requested" payload in
      Check.equal
        (Printf.sprintf "the gateway's status for %s: %s" (Check.shown payload)
           (Call.shown reply.text))
        (`Int 400) (`Int reply.status))
    [ `Assoc []; `Assoc [ ("jobType", str "mark") ] ];
  D.settle ();
  Check.equal "the job's status" (str "pending")
    (str (D.status_now creator pending))

(* A linking job's cancellation, announced. *)
let stopped (r : D.running) =
  [
    ("jobId", str r.ref.job_id);
    ("jobType", str "mark");
    ("resourceId", Check.at r.job [ "params"; "resourceId" ]);
    ("outcome", str "cancelled");
    ("requester", str r.creator.did);
  ]

let worker_stopped w =
  let r = D.running ~job:linking w in
  D.cancel r.worker r.ref;
  concluded w r.ref.job_id (stopped r);
  lacks "the conclusion" (D.concluded w r.ref.job_id).payload [ "cancelledBy" ];
  let status =
    D.until_status r.creator r.ref.job_id "the job to be cancelled" "cancelled"
  in
  has "the status" status [ "completedAt" ];
  lacks "the status" status [ "cancelledBy" ]

let asked_stopped w =
  let r = D.running ~job:linking w in
  let canceller = D.person w "canceller" in
  Check.that "it answers true"
    (D.cancelled (D.cancel_request canceller (named r.ref.job_id)));
  D.settle ();
  D.cancel r.worker r.ref;
  concluded w r.ref.job_id (("cancelledBy", str canceller.did) :: stopped r);
  let status =
    D.until_status r.creator r.ref.job_id "the job to be cancelled" "cancelled"
  in
  Check.equal "who cancelled it" (str canceller.did)
    (Check.at status [ "cancelledBy" ]);
  lacks "the status" status [ "cancelRequestedBy" ]

let finished_stays w =
  let r = D.running ~job:linking w in
  D.fail
    ~extra:[ ("failureClass", str "deterministic") ]
    r.worker r.ref "broken";
  ignore
    (D.until_status r.creator r.ref.job_id "the job to fail" "failed"
      : Yojson.Safe.t);
  D.cancel r.worker r.ref;
  unconcluded w r.ref.job_id;
  Check.equal "the job's status" (str "failed")
    (str (D.status_now r.creator r.ref.job_id))

let tests implementations =
  with_dispatcher implementations "job:cancel-requested"
    [
      case "answers false for a job it does not know" unknown;
      case
        "cancels a pending job named by id: answered true, recorded with who \
         asked, announced, and never claimable after"
        pending;
      case
        "leaves a running job named by id to its worker, and answers true: it \
         is accepted, not stopped, and the record keeps who asked first"
        running;
      case
        "answers false for a finished job, and leaves it as it was, unannounced"
        finished;
      case
        "cancels the job a request names and no other, of its type or of \
         another"
        only_named;
      case
        "refuses at the door a request that names no job: a cancellation \
         selects by id, and no other way"
        by_id_only;
    ]
  @ with_dispatcher implementations "job:cancel"
      [
        case
          "cancels the running job its worker stopped unasked, naming nobody \
           as having asked, and announces it"
          worker_stopped;
        case
          "cancels the running job its worker stopped as asked, by who asked, \
           and announces it"
          asked_stopped;
        case "leaves a finished job as it was, unannounced" finished_stays;
      ]
