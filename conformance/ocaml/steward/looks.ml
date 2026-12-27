(* When the Steward looks (STEWARD.md § When it looks): what it finds with no
   event to tell it, at its start, by its clock and by the jobs it hears of; and
   what it does about what it could not read or ask for, and after the queue was
   lost. *)

open Xynolog_conformance
open Support
open Case

(* ── What it was never told ────────────────────────────────────────── *)

let there_before w =
  let owner = D.person w "owner" in
  let pdfs = List.init 3 (fun _ -> D.recorded w owner ~told:false) in
  D.restart_dispatcher w;
  List.iter (fun pdf -> ignore (asked w pdf : Yojson.Safe.t)) pdfs

let more_than_a_page w =
  let owner = D.person w "owner" in
  let pdfs = List.init 230 (fun _ -> D.recorded w owner ~told:false) in
  D.restart_dispatcher w;
  List.iter (fun pdf -> ignore (asked ~timeout:60.0 w pdf : Yojson.Safe.t)) pdfs

(* So that the newest resource has the newest job, which is handed out first. *)
let oldest_asked_first w =
  let owner = D.person w "owner" in
  let pdfs =
    List.map
      (fun hours ->
        D.recorded w owner ~told:false
          ~created:(Record_standin.ago (hours * 3600)))
      [ 2; 3; 1 ]
  in
  D.restart_dispatcher w;
  List.iter (fun pdf -> ignore (asked w pdf : Yojson.Safe.t)) pdfs;
  let worker = D.worker w "reader" in
  Check.equal "the texts, by how new their resources are"
    (units (List.map (fun nth -> D.rules_job (List.nth pdfs nth)) [ 2; 0; 1 ]))
    (units (List.map (fun _ -> D.id_of (D.claimed worker [ texts ])) pdfs))

(* The queue has the rule's job before the Steward is there, and a worker has
   it. *)
let what_the_queue_had w =
  let pdf = D.recorded w (D.person w "owner") in
  ignore (taken w pdf : D.client * D.job_ref);
  D.restart_dispatcher w;
  only w pdf [ D.rules_job pdf ]

let told_by_a_mark_job w =
  let pdf = D.recorded w (D.person w "owner") ~told:false in
  let _, job_id = to_be_marked w pdf in
  ignore (asked w pdf : Yojson.Safe.t);
  only w pdf [ job_id; D.rules_job pdf ]

let found_by_the_clock w =
  let pdf = D.recorded w (D.person w "owner") ~told:false in
  ignore (asked w pdf : Yojson.Safe.t)

(* Its look at its start has come and gone. *)
let once_its_stream_opens_again w =
  let pdf = D.recorded w (D.person w "owner") ~told:false in
  only w pdf [];
  D.without_gateway w ignore;
  ignore (asked ~timeout:30.0 w pdf : Yojson.Safe.t)

(* Beside one that has its text there is one whose job failed, which is to be
   asked for in a day; one it has given up on; and one whose job is open. *)
let nobody_again_and_again w =
  let owner = D.person w "owner" in
  ignore (D.recorded w owner ~has_text:true : Record_standin.resource);
  let ask () =
    let pdf = D.recorded w owner in
    ignore (asked w pdf : Yojson.Safe.t);
    D.rules_job pdf
  in
  fails_for_good w (ask ());
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request owner (named (ask ()))));
  ignore (ask () : string);
  let read () =
    `Assoc
      (List.map
         (fun channel -> (channel, `Int (D.reads w channel)))
         Record_standin.[ resources_read; resource_read; events_read ])
  in
  let ticks n = D.settle ~seconds:(n *. D.timing w "tickMs") () in
  ticks 3.0;
  let before = read () in
  ticks 6.0;
  Check.equal "how often the record was read" before (read ())

(* ── What it could not read, or ask for ────────────────────────────── *)

let archivist_away w =
  let owner = D.person w "owner" in
  D.stop_browser w;
  let pdf = D.recorded w owner in
  only w pdf [];
  D.start_browser w D.vocabulary;
  ignore (asked w pdf : Yojson.Safe.t)

let queue_away w =
  let owner = D.person w "owner" in
  Nats.down w.D.broker;
  let pdf = D.recorded w owner in
  D.settle ~seconds:(3.0 *. D.timing w "tickMs") ();
  Nats.up w.broker;
  ignore (asked ~timeout:30.0 w pdf : Yojson.Safe.t);
  only w pdf [ D.rules_job pdf ]

(* The list of the jobs is refused for good as it starts: it says that it is
   idle, and asks for the list no more until its next look at everything. *)
let list_refused w =
  let list = "job:list-requested" in
  let pdf =
    D.refusing w list @@ fun proxy _ ->
    let from = Dynarray.length proxy.requests in
    D.restart_dispatcher w;
    D.logged w [ "The Steward is idle"; list ];
    let pdf = D.recorded w (D.person w "owner") in
    D.settle ~seconds:(6.0 *. D.timing w "tickMs") ();
    let asked =
      List.filteri (fun nth _ -> nth >= from) (Dynarray.to_list proxy.requests)
      |> List.filter (fun r -> D.emitted_on list r <> None)
    in
    Check.equal "how often it asked for the list" (`Int 1)
      (`Int (List.length asked));
    only w pdf [];
    pdf
  in
  ignore (asked ~timeout:20.0 w pdf : Yojson.Safe.t)

(* ── What outlives it, and what does not ───────────────────────────── *)

let one_job_after_a_crash w =
  let pdf = D.recorded w (D.person w "owner") in
  ignore (asked w pdf : Yojson.Safe.t);
  D.crash_and_restart w;
  only w pdf [ D.rules_job pdf ]

let queue_lost_while_waiting w =
  let pdf = D.recorded w (D.person w "owner") in
  ignore (asked w pdf : Yojson.Safe.t);
  D.with_a_new_queue w;
  Run.eventually "the job to be asked for again" 10.0 (fun () ->
      if ids_for w pdf = [ str (D.rules_job pdf) ] then Some () else None)

let queue_lost_while_running w =
  let pdf = D.recorded w (D.person w "owner") in
  let worker, ref = taken w pdf in
  ignore
    (Record_standin.append pdf "job:assigned"
       [
         ("jobId", str ref.job_id);
         ("jobType", str "yield");
         ("yields", str "anchored-text");
         ("resourceId", str pdf.id);
         ("holder", str worker.did);
         ("requester", str pdf.creator);
         ("rule", str (Rule_jobs.name ()));
       ]
      : Yojson.Safe.t);
  D.with_a_new_queue w;
  ignore (asked ~number:2 w pdf : Yojson.Safe.t);
  only w pdf [ D.rules_job ~number:2 pdf ]

let tests implementations =
  with_steward implementations "when the Steward looks"
    [
      case "asks at its start for what the record lacked before it" there_before;
      case "reads the whole list of resources, however many pages it has"
        more_than_a_page;
      case
        "asks for the oldest resource's text first, so that the newest \
         resource's is handed out first"
        oldest_asked_first;
      case "asks for no text that a job was open for before it started"
        what_the_queue_had;
      case
        "asks for the text of a resource no event told it of, when somebody's \
         mark job on it waits"
        told_by_a_mark_job;
      case "asks for nothing twice when it is killed after it asked"
        one_job_after_a_crash;
      case
        "asks again under the same id when the queue is lost while the job \
         waits"
        queue_lost_while_waiting;
      case
        "asks again under the next number when the queue is lost while a \
         worker has the job"
        queue_lost_while_running;
    ]
  @ with_steward implementations
      ~timing:[ ("retentionSweepMs", 1_000) ]
      "the look at everything"
      [ case "finds by the clock what no event told it of" found_by_the_clock ]
  @ with_steward implementations ~proxied:true "a stream that opens again"
      [
        case "finds what no event told it of once its stream has opened again"
          once_its_stream_opens_again;
      ]
  @ with_steward implementations
      ~timing:[ ("tickMs", 500) ]
      "what it could not read or ask for"
      [
        case
          "asks for nothing on a guess, and goes on when the Archivist is back"
          archivist_away;
        case "asks again once the queue takes jobs again" queue_away;
        case
          "reads nothing of the record at a tick, whatever it waits for, asks \
           for later or has given up on"
          nobody_again_and_again;
      ]
  @ with_steward implementations ~proxied:true
      ~timing:[ ("tickMs", 200); ("retentionSweepMs", 8_000) ]
      "a list of the jobs that is refused for good"
      [
        case
          "has it say that it is idle, and ask for the list again at its next \
           look at everything and not before"
          list_refused;
      ]
