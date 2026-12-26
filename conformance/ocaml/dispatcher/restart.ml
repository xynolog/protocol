(* Restarts, the broker and the gateway (JOBS.md § Storage, § job:queued,
   § job:announce, § Periodic work): the queue outlives its dispatcher, a
   restarted dispatcher wakes workers for the pending jobs it receives and
   says how each job it receives stands, and the dispatcher rides out its
   broker and its gateway going away and coming back. *)

open Xynolog_conformance
open Support
open Case

(* Admit a job once the queue is reachable again; a request made while it
   reconnects may be refused. *)
let admitted_again creator params =
  Run.eventually "the queue to admit jobs again" 30.0 (fun () ->
      let answer =
        D.create ~resource_id:(D.resource_id ()) creator "mark" (`Assoc params)
      in
      if answer.ok then Some (D.job_id_of answer) else None)

let with_timing changes document =
  List.fold_left
    (fun d (name, ms) -> Edit.set_at [ "timing"; name ] (`Int ms) d)
    document changes

(* However many jobs wait, a worker is woken for the next: the broker holds
   none back until another is settled. Nor does one whose consumer was made to,
   as a dispatcher's before this rule was. *)
let any_number_waits w =
  let durable = (Protocol.tables ()).jobs_storage.consumer.durable_name
  and stream = (Protocol.tables ()).jobs_storage.stream.name in
  let consumer = Printf.sprintf "%s.%s" stream durable in
  let broker = Nats.connect w.D.broker.port in
  Fun.protect ~finally:broker.close @@ fun () ->
  let limit () =
    Check.at
      (Nats.jetstream broker ("CONSUMER.INFO." ^ consumer) (`Assoc []))
      [ "config" ]
  in
  let config = limit () in
  let limited = Edit.set_at [ "max_ack_pending" ] (`Int 1) config in
  ignore
    (Nats.jetstream broker
       ("CONSUMER.DURABLE.CREATE." ^ consumer)
       (`Assoc [ ("stream_name", str stream); ("config", limited) ])
      : Yojson.Safe.t);
  Check.equal "the limit the consumer was given" (`Int 1)
    (Check.at (limit ()) [ "max_ack_pending" ]);
  D.restart_dispatcher w;
  Check.equal "the limit the next dispatcher left it"
    (`Int (Protocol.tables ()).jobs_storage.consumer.max_ack_pending)
    (Check.at (limit ()) [ "max_ack_pending" ]);
  let creator = D.person w "creator" in
  for _ = 1 to 3 do
    ignore (mark creator [ motivation "commenting" ] : string)
  done

let stop (w : D.t) = ignore (Dispatcher.stop w.dispatcher : int option)

(* Start the dispatcher after one that has stopped, longer after than the
   acknowledgement window: the broker delivers it every job that one held as
   soon as it connects. *)
let start_next w =
  D.settle ~seconds:(2.0 *. D.timing w "ackWaitMs") ();
  D.restart_dispatcher w

let wakes_at_once w =
  let creator = D.person w "creator" in
  let job_id = mark creator [ motivation "commenting" ] in
  ignore (D.woken w job_id : Bus_stream.frame);
  stop w;
  start_next w;
  ignore (D.woken ~n:2 ~timeout:5.0 w job_id : Bus_stream.frame)

let announces_unfinished w =
  let r = D.running w in
  let waiting = mark r.creator [ motivation "assessing" ] in
  let jobs = [ (r.ref.job_id, 2); (waiting, 1) ] in
  List.iter
    (fun (job_id, revision) ->
      ignore
        (D.announced w job_id "as it stands" (revision_is revision)
          : Yojson.Safe.t))
    jobs;
  stop w;
  let heard =
    List.map (fun (job_id, _) -> List.length (D.announcements w job_id)) jobs
  in
  start_next w;
  List.iter2
    (fun (job_id, _) before ->
      let again =
        Run.eventually (job_id ^ " to be announced again") 10.0 (fun () ->
            List.nth_opt (D.announcements w job_id) before)
      in
      Check.equal "the job announced again, as its status is answered"
        (D.status_of r.creator job_id)
        again)
    jobs heard;
  D.complete r.worker r.ref

let announces_unannounced_end w =
  let r = D.running w in
  let job_id = r.ref.job_id in
  let ended = revision_is 3 in
  D.refusing_announcements w (fun refused ->
      D.complete r.worker r.ref;
      refused job_id "complete" (says ended);
      stop w);
  Check.that "nobody has heard of the end"
    (not (List.exists ended (D.announcements w job_id)));
  start_next w;
  is_job "the job announced" "complete" (D.announced w job_id "complete" ended)

let keeps_every_job w =
  let r = D.running w in
  D.complete
    ~result:(`Assoc [ ("found", `Int 0); ("persisted", `Int 0) ])
    r.worker r.ref;
  let creator = D.person w "creator" in
  ignore
    (D.until_status creator r.ref.job_id "the job to complete" "complete"
      : Yojson.Safe.t);
  let pending = mark creator [ motivation "assessing" ] in
  D.restart_dispatcher w;
  ignore (D.woken ~n:2 w pending : Bus_stream.frame);
  Check.equal "the finished job's status" (str "complete")
    (Check.at (D.status_of creator r.ref.job_id) [ "status" ]);
  Check.equal "the job a claim hands out after the restart" (str pending)
    (str
       (D.id_of
          (D.claimed (D.worker w "after-restart") [ D.marks "assessing" ])))

let dead_dispatcher_recovered w =
  let r = D.running w in
  D.crash_and_restart
    ~change:(with_timing [ ("tickMs", 300); ("staleRunningMs", 1_000) ])
    w;
  ignore
    (D.until_status ~timeout:15.0 r.creator r.ref.job_id
       "the sweep to re-queue the job" "pending"
      : Yojson.Safe.t);
  let retried = D.claimed_again ~by:(D.worker w "recovery") w r in
  Check.matching "the retried job's metadata"
    [ ("id", str r.ref.job_id); ("retryCount", `Int 1) ]
    (Check.at retried [ "metadata" ]);
  D.restart_dispatcher
    ~change:
      (with_timing
         [
           ("tickMs", List.assoc "tickMs" Dispatcher.quiet_timing);
           ( "staleRunningMs",
             List.assoc "staleRunningMs" Dispatcher.quiet_timing );
         ])
    w

let broker_restart w =
  Nats.restart w.D.broker;
  let creator = D.person w "creator" in
  let worker = D.worker w "after-broker" in
  let job_id =
    admitted_again creator
      [
        motivation "tagging";
        ("schemaId", str "irac");
        ("categories", `List [ str "Rule" ]);
      ]
  in
  ignore (D.woken w job_id : Bus_stream.frame);
  Check.equal "the job a claim hands out" (str job_id)
    (str (D.id_of (D.claimed worker [ D.marks "tagging" ])))

let broker_outage w =
  Nats.down w.D.broker;
  D.settle ~seconds:30.0 ();
  Nats.up w.broker;
  let creator = D.person w "creator" in
  let job_id = admitted_again creator [ motivation "commenting" ] in
  ignore (D.woken w job_id : Bus_stream.frame);
  Check.equal "the job a claim hands out" (str job_id)
    (str
       (D.id_of
          (D.claimed (D.worker w "after-outage") [ D.marks "commenting" ])))

let original = { Nats.user = "dispatcher"; password = "original" }

let other_credentials w =
  let creator = D.person w "creator" in
  let highlighting = [ motivation "highlighting" ] in
  ignore (mark creator highlighting : string);
  Nats.restart ~credentials:{ original with password = "rotated" } w.D.broker;
  let refused () =
    let answer =
      D.create ~resource_id:(D.resource_id ()) creator "mark"
        (`Assoc highlighting)
    in
    Check.equal "the reply's channel"
      (str (Protocol.operation_for "job:create").failure)
      (str answer.channel)
  in
  refused ();
  D.settle ~seconds:2.0 ();
  refused ();
  (* A dispatcher started with the broker's credentials serves again. *)
  Nats.restart ~credentials:original w.broker;
  D.restart_dispatcher w;
  ignore (mark creator highlighting : string)

(* Nothing but the sweep changes a job while the dispatcher hears nobody. *)
let gateway_outage w =
  let r = D.running ~job:D.Yield w in
  let back = ref Ptime.epoch in
  D.without_gateway w (fun () ->
      D.settle ~seconds:(2.0 *. D.timing w "staleRunningMs") ();
      back := Ptime_clock.now ());
  let job = D.announced w r.ref.job_id "failed" (revision_is 3) in
  is_job "the job announced" "failed" job;
  Check.that "the job ended while the gateway was away"
    (Ptime.is_earlier (moment job [ "completedAt" ]) ~than:!back)

let tests implementations =
  (* The acknowledgement window is short so the broker hands a stopped
     dispatcher's deliveries to the next within the case; the tick is long,
     so a wake-up inside the case is never the tick's. *)
  with_dispatcher implementations ~proxied:true
    ~timing:[ ("ackWaitMs", 1_000) ]
    "a restarted dispatcher"
    [
      case
        "wakes workers for the pending jobs it receives at once, not at its \
         first tick"
        wakes_at_once;
      case "announces again each job that has not ended" announces_unfinished;
      case
        "announces the end of a job that the one before it wrote and could not \
         announce"
        announces_unannounced_end;
      case
        "keeps every job: a pending job is claimable, and a finished one still \
         reads back"
        keeps_every_job;
      case
        "recovers a job whose dispatcher died while it ran, through the \
         dead-worker sweep of the next"
        dead_dispatcher_recovered;
    ]
  @ with_dispatcher implementations "how many jobs may wait"
      [
        case
          "wakes a worker for each, however many wait, also on a broker whose \
           consumer was made to hold them back"
          any_number_waits;
      ]
  @ with_dispatcher implementations "the queue's broker restarting"
      [
        case
          "is ridden out: once the broker is back, jobs are admitted and \
           claimed again"
          broker_restart;
        case ~timeout:120.0
          "is ridden out even when the broker stays away longer than the \
           client's own reconnect budget"
          broker_outage;
      ]
  @ with_dispatcher implementations ~credentials:original
      "the queue's broker returning with other credentials"
      [
        case
          "is not recovered from: jobs are refused rather than accepted and \
           lost"
          other_credentials;
      ]
  @ with_dispatcher implementations ~proxied:true
      ~timing:
        [ ("ackWaitMs", 1_000); ("tickMs", 300); ("staleRunningMs", 1_000) ]
      "the dispatcher's gateway going away"
      [
        case
          "is ridden out: a job that ends meanwhile is announced once the \
           gateway is back"
          gateway_outage;
      ]
