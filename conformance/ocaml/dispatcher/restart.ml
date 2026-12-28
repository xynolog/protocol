(* Restarts, the broker and the gateway (JOBS.md § Storage, § job:announce): the
   queue outlives its dispatcher, one that starts says how each job stands that
   has not ended, which wakes workers for those that wait, and the dispatcher
   rides out its broker and its gateway going away and coming back. Whoever holds
   a job holds it through all of that. *)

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
      if answer.ok then Some (D.id_of (D.response answer [])) else None)

(* However many jobs wait, a dispatcher that starts says how each stands: the
   broker holds none back until another is settled. Nor does one whose consumer
   was made to, by whoever made it. *)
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
  let jobs = List.init 3 (fun _ -> mark creator [ motivation "commenting" ]) in
  let heard = List.map (fun id -> List.length (D.announcements w id)) jobs in
  D.crash_and_restart w;
  List.iter2
    (fun job_id before ->
      ignore (D.announced_again w job_id ~before : Yojson.Safe.t))
    jobs heard

let stop (w : D.t) = ignore (Dispatcher.stop w.dispatcher : int option)

(* Start the dispatcher after one that has stopped, longer after than the
   acknowledgement window: the broker delivers it every job that one held as
   soon as it connects. *)
let start_next w =
  D.pause ~seconds:(2.0 *. D.timing w "ackWaitMs") ();
  D.restart_dispatcher w

let announces_unfinished w =
  let r = D.running w in
  let waiting = mark r.creator [ motivation "assessing" ] in
  let jobs = [ (r.held.id, 2); (waiting, 1) ] in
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
      Check.equal "the job announced again, as its status is answered"
        (D.status_of r.creator job_id)
        (D.announced_again w job_id ~before))
    jobs heard;
  is_job "the job, whose holder ends it" "complete" (D.complete r.held)

let announces_unannounced_end w =
  let r = D.running w in
  let job_id = r.held.id in
  let ended = revision_is 3 in
  D.refusing_announcements w (fun refused ->
      ignore (D.complete r.held : Yojson.Safe.t);
      refused job_id "complete" (says ended);
      stop w);
  Check.that "nobody has heard of the end"
    (not (List.exists ended (D.announcements w job_id)));
  start_next w;
  is_job "the job announced" "complete" (D.announced w job_id "complete" ended)

let keeps_every_job w =
  let r = D.running w and held = D.running ~job:linking w in
  let ended = D.complete ~result:counts r.held in
  D.checkpoint
    ~unit_cursors:[ ("Person", cursor 9 5 4 4 0) ]
    held.held [ "Person" ];
  let job =
    D.until r.creator held.held.id "the checkpoint to be written"
      (revision_is 3)
  in
  let waiting = mark r.creator [ motivation "assessing" ] in
  D.restart_dispatcher w;
  Check.equal "the job that had ended" ended (D.status_of r.creator r.held.id);
  Check.equal "the job that is held" job (D.status_of r.creator held.held.id);
  Check.equal "the job a claim is given" (str waiting)
    (str (D.claimed (D.worker w "after-restart") [ D.marks "assessing" ]).id)

(* Whoever holds a job does so though the dispatcher that gave it out died: they
   are given it again, say how far they are, and end it. *)
let holds_through_a_crash w =
  let r = D.running w in
  D.crash_and_restart w;
  Check.equal "the job, which its holder is given again" r.held.job
    (D.taken r.held.holder r.held.id).job;
  D.report_progress r.held (D.percentage 50);
  ignore
    (D.announced w r.held.id "with its progress" (fun job ->
         Protocol.at job [ "progress" ] = Some (D.percentage 50))
      : Yojson.Safe.t);
  let ended = D.complete ~result:counts r.held in
  is_job "the job" "complete" ended;
  log_is w ended [ "job:assigned"; "job:completed" ]

(* The end is in the log, and the dispatcher died before it had it in the
   queue. *)
let ends_what_the_last_wrote w =
  let r = D.running w in
  D.meeting w
    (fun _ -> D.Unheard)
    (fun () ->
      let settled, settling = Eio.Promise.create () in
      Eio.Fiber.first
        (fun () ->
          ignore (D.settle r.held "completed" [] : D.answer);
          failwith "the end was answered, and the dispatcher lives")
        (fun () ->
          Run.eventually "the end to be in the log" 10.0 (fun () ->
              if List.length (event_types w r.held.job) = 2 then Some ()
              else None);
          Eio.Promise.resolve settling ());
      Eio.Promise.await settled;
      Dispatcher.crash w.dispatcher);
  D.restart_dispatcher w;
  is_job "the job, by the queue" "running" (D.status_of r.creator r.held.id);
  let ended = D.complete r.held in
  is_job "the job, once its holder says the end again" "complete" ended;
  log_is w ended [ "job:assigned"; "job:completed" ]

(* Nothing of it is made again from the log: whoever held a job is told that there
   is none, who follows it that the queue has let go of it, and a worker that it
   has to register. *)
let lost_with_its_broker w =
  let r = D.running w in
  let c = D.worker w "registered" in
  let worker = Fresh.uuid () in
  ignore
    (D.registered c [ D.entry ~id:worker [ D.marks "commenting" ] ]
      : Yojson.Safe.t list);
  D.with_a_new_queue w;
  refused "job:settle" "job-not-found" (D.settle r.held "completed" []);
  Run.eventually "the queue to be heard to let go of the job" 10.0 (fun () ->
      if D.times_let_go w r.held.id > 0 then Some () else None);
  refused "job:claim" "not-registered" (D.claim_by c worker)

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
  Check.equal "the job a claim is given" (str job_id)
    (str (D.claimed worker [ D.marks "tagging" ]).id)

let broker_outage w =
  Nats.down w.D.broker;
  D.pause ~seconds:30.0 ();
  Nats.up w.broker;
  let creator = D.person w "creator" in
  let job_id = admitted_again creator [ motivation "commenting" ] in
  Check.equal "the job a claim is given" (str job_id)
    (str (D.claimed (D.worker w "after-outage") [ D.marks "commenting" ]).id)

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
  D.pause ~seconds:2.0 ();
  refused ();
  (* A dispatcher started with the broker's credentials serves again. *)
  Nats.restart ~credentials:original w.broker;
  D.restart_dispatcher w;
  ignore (mark creator highlighting : string)

(* Nobody can say anything of a job while the dispatcher hears nobody, and
   nothing becomes of one meanwhile. *)
let gateway_outage w =
  let r = D.running w in
  D.without_gateway w (fun () -> D.pause ~seconds:3.0 ());
  Check.equal "the job, which its holder has still" r.held.job
    (D.status_of r.creator r.held.id);
  let ended = D.complete ~result:counts r.held in
  Check.equal "the job, as its end is announced" ended
    (D.announced w r.held.id "complete" (revision_is 3))

let tests implementations =
  (* The acknowledgement window is short so that the broker hands a stopped
     dispatcher's deliveries to the next within the case. *)
  with_dispatcher implementations ~proxied:true
    ~timing:[ ("ackWaitMs", 1_000) ]
    "a restarted dispatcher"
    [
      case "announces again each job that has not ended" announces_unfinished;
      case
        "announces the end of a job that the one before it wrote and could not \
         announce"
        announces_unannounced_end;
      case
        "keeps every job: one that waits is given out, one that is held is its \
         holder's, with what was finished of it, and one that ended reads back"
        keeps_every_job;
      case "leaves a job with its holder, though the one that gave it out died"
        holds_through_a_crash;
      case
        "ends a job by the end that the one before it had recorded, once its \
         holder says it again"
        ends_what_the_last_wrote;
    ]
  @ with_dispatcher implementations "a queue that is lost with its broker"
      [
        case
          "is not made again: whoever held a job is told that there is none, \
           whoever follows it hears so, and each worker has to register"
          lost_with_its_broker;
      ]
  @ with_dispatcher implementations
      ~timing:[ ("ackWaitMs", 1_000) ]
      "how many jobs may wait"
      [
        case
          "are any number: one that starts announces each that waits, also on \
           a broker whose consumer was made to hold them back"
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
      ~timing:[ ("ackWaitMs", 1_000) ]
      "the dispatcher's gateway going away"
      [
        case
          "is ridden out: a job is its holder's still once the gateway is \
           back, and its end is announced"
          gateway_outage;
      ]
