(* What becomes of a job is an event of its resource's log before it is so in the
   queue (JOBS.md § The record comes first): where the Archivist does not write
   it, or does not say so, nothing is so, whoever asked is told, and may ask
   again. *)

open Xynolog_conformance
open Support
open Case

(* A request that needs the record, about one job. *)
type request = {
  channel : string;
  send : unit -> D.answer;
  about : string;  (** The job's id. *)
  before : string list;  (** The job's events by the log, before it is sent. *)
  adds : string;  (** The event it adds. *)
}

let waiting w = mark (D.person w "creator") [ motivation "commenting" ]

let a_take w =
  let about = waiting w and holder = D.person w "holder" in
  {
    channel = "job:take";
    send = (fun () -> D.take holder about);
    about;
    before = [];
    adds = "job:assigned";
  }

let a_claim w =
  let about = waiting w and c = D.worker w "claims" in
  let worker = Fresh.uuid () in
  ignore
    (D.registered c [ D.entry ~id:worker [ D.marks "commenting" ] ]
      : Yojson.Safe.t list);
  {
    channel = "job:claim";
    send = (fun () -> D.claim_by c worker);
    about;
    before = [];
    adds = "job:assigned";
  }

let an_end ?(outcome = "completed") ?(members = []) w =
  let r = D.running w in
  {
    channel = "job:settle";
    send = (fun () -> D.settle r.held outcome members);
    about = r.held.id;
    before = [ "job:assigned" ];
    adds = "job:" ^ outcome;
  }

let a_stop w =
  let about = waiting w and asker = D.person w "asker" in
  {
    channel = "job:cancel-requested";
    send = (fun () -> D.stop asker about);
    about;
    before = [];
    adds = "job:cancelled";
  }

let a_stop_of_one_held w =
  let r = D.running w and asker = D.person w "asker" in
  {
    channel = "job:cancel-requested";
    send = (fun () -> D.stop asker r.held.id);
    about = r.held.id;
    before = [ "job:assigned" ];
    adds = "job:cancel-accepted";
  }

let assignments = [ ("a take", a_take); ("a claim", a_claim) ]

let others =
  [
    ("the end of an attempt", fun w -> an_end w);
    ("a stop of a job that waits", a_stop);
    ("a stop of a job that is held", a_stop_of_one_held);
  ]

let requests = assignments @ others

(* What [asked] answers, which must come before a client gives up. *)
let in_time asked =
  let started = Run.steady () in
  let answer = asked () in
  let took = Run.steady () -. started in
  let limit =
    float_of_int (Protocol.client_timing "jobClaimTimeoutMs") /. 1000.0
  in
  Check.that
    (Printf.sprintf "it was answered in %.1f s, under %.1f" took limit)
    (took < limit);
  answer

let no_answer channel answer =
  refused channel "no-answer-in-time" ~fill:[ ("who", "Archivist") ] answer

(* It is sent again, and is so now. *)
let sent_again w request ~events =
  let answer = request.send () in
  if not answer.ok then D.refused_with request.channel answer;
  let job = D.job_in answer in
  if request.channel <> "job:claim" then
    Check.that "it is so, sent again" (D.accepted answer);
  log_is w job (request.before @ events)

(* [meets] is how the Archivist meets the event, of which nothing is written, and
   [refusal] what the request must be answered with. *)
let nothing_is_so made ~meets ~refusal w =
  let request = made w in
  let reader = D.person w "reader" in
  let job = D.status_of reader request.about in
  D.meeting w
    (fun _ -> meets)
    (fun () -> refusal request (in_time request.send));
  unchanged w reader job;
  log_is w job request.before;
  sent_again w request ~events:[ request.adds ]

let not_answered made =
  nothing_is_so made ~meets:D.Silent ~refusal:(fun request ->
      no_answer request.channel)

let cannot_write = "No space left on device"

let not_written made =
  nothing_is_so made ~meets:(D.Refuses cannot_write)
    ~refusal:(fun request answer ->
      Check.equal "the channel it is answered on"
        (str (Protocol.operation_for request.channel).failure)
        (str answer.channel);
      member_is "its code"
        (Some (str (D.code_word Peer_unavailable)))
        (D.code_of answer);
      member_is "its words, the Archivist's"
        (Some (str cannot_write))
        (D.message_of answer))

(* The event is in the log, and the dispatcher was not told. The queue has the
   job as it was; sent again, what was asked is so, by the event that is there. *)
let written_unheard made w =
  let request = made w in
  let reader = D.person w "reader" in
  let job = D.status_of reader request.about in
  D.meeting w
    (fun _ -> D.Unheard)
    (fun () -> no_answer request.channel (in_time request.send));
  unchanged w reader job;
  log_is w job (request.before @ [ request.adds ]);
  sent_again w request ~events:[ request.adds ]

(* An assignment that nobody was told of: the job waits, and whoever takes it is
   in the attempt after. *)
let assigned_unheard made w =
  let request = made w in
  let reader = D.person w "reader" in
  let job = D.status_of reader request.about in
  D.meeting w
    (fun _ -> D.Unheard)
    (fun () -> no_answer request.channel (in_time request.send));
  unchanged w reader job;
  let held = D.taken (D.person w "sooner") request.about in
  Check.equal "the attempt they are in" (`Int 2) (`Int held.attempt);
  log_is w job [ "job:assigned"; "job:assigned" ];
  last_event w job "job:assigned"
    [ ("attempt", `Int 2); ("holder", str held.holder.did) ]

(* What one end was told of, its holder then says otherwise. *)
let another_end_unheard w =
  let r = D.running w in
  D.meeting w
    (fun _ -> D.Unheard)
    (fun () ->
      no_answer "job:settle"
        (in_time (fun () -> D.settle r.held "completed" [])));
  let job =
    not_so "job:settle"
      (D.settle r.held "failed" [ ("error", str "it took too long") ])
  in
  is_job "the job, by the log" "complete" job;
  log_is w job [ "job:assigned"; "job:completed" ];
  Check.equal "the job, which the queue has so now" job
    (D.status_of r.creator r.held.id)

(* It is the stop that the queue learns of from the log. *)
let let_go_after_a_stop_unheard w =
  let r = D.running w and asker = D.person w "asker" in
  D.meeting w
    (fun _ -> D.Unheard)
    (fun () ->
      no_answer "job:cancel-requested"
        (in_time (fun () -> D.stop asker r.held.id)));
  let ended = D.release r.held in
  is_job "the job let go of" "cancelled" ended;
  Check.equal "who asked for it to stop" (str asker.did)
    (Check.at ended [ "cancelRequested"; "by" ]);
  log_is w ended [ "job:assigned"; "job:cancel-accepted"; "job:cancelled" ]

let failed_unheard w =
  let request =
    an_end w ~outcome:"failed" ~members:[ ("error", str "the model timed out") ]
  in
  D.meeting w
    (fun _ -> D.Unheard)
    (fun () -> no_answer request.channel (in_time request.send));
  let job = D.must_accept "job:settle" (request.send ()) in
  is_job "the job, which waits again" "pending" job;
  Check.equal "the retries it has spent" (`Int 1)
    (Check.at job [ "metadata"; "retryCount" ]);
  Check.equal "why the attempt failed"
    (str "the model timed out")
    (Check.at job [ "lastAttempt"; "error" ]);
  log_is w job [ "job:assigned"; "job:failed" ]

let several_at_once w =
  let requests = List.map (fun (_, made) -> made w) requests in
  D.meeting w
    (fun _ -> D.Silent)
    (fun () ->
      List.iter2
        (fun request answer -> no_answer request.channel answer)
        requests
        (Eio.Fiber.List.map (fun request -> in_time request.send) requests))

let while_it_is_away w =
  let request = a_take w in
  D.stop_archivist w;
  Fun.protect
    ~finally:(fun () -> D.start_archivist w D.vocabulary)
    (fun () ->
      member_is "the refusal's code"
        (Some (str (D.code_word Peer_unavailable)))
        (D.code_of (in_time request.send)));
  sent_again w request ~events:[ request.adds ]

(* The Archivist cannot write to one resource's log. *)
let keeps_nobody_from_the_rest w =
  let creator = D.person w "creator" in
  let broken = D.resource_id () in
  let asked ?resource_id () =
    mark ?resource_id creator [ motivation "assessing" ]
  in
  let first = asked ~resource_id:broken () in
  let second = asked () in
  let c = D.worker w "assesses" in
  let claims () = D.claim c [ D.marks "assessing" ] in
  let is_refused () =
    member_is "the refusal of the claim"
      (Some (str cannot_write))
      (D.message_of (claims ()))
  in
  let gives what job_id =
    let answer = claims () in
    if not answer.ok then D.refused_with "job:claim" answer;
    let held = D.given c answer in
    Check.equal what (str job_id) (str held.id);
    ignore (D.complete held : Yojson.Safe.t)
  in
  D.meeting w
    (fun payload ->
      if Check.at payload [ "resourceId" ] = str broken then
        Refuses cannot_write
      else Appends)
    (fun () ->
      is_refused ();
      let third = asked () in
      gives "the job asked for before that" second;
      is_refused ();
      gives "the job asked for before that" third;
      is_refused ());
  let last = asked () in
  gives "the first, once it can be recorded" first;
  gives "the last" last

let no_such_resource w =
  let creator = D.person w "creator" in
  let missing = D.resource_id () in
  D.is_missing w missing;
  let ended what job =
    is_job what "failed" job;
    Check.equal (what ^ "'s error") (str "Resource not found")
      (Check.at job [ "error" ]);
    List.iter
      (fun member -> lacks what job [ member ])
      [ "attempt"; "holder"; "startedAt"; "progress" ];
    log_is w job []
  in
  let asked () =
    mark ~resource_id:missing creator
      [
        motivation "tagging";
        ("schemaId", str "irac");
        ("categories", `List [ str "Issue" ]);
      ]
  in
  let taken = asked () in
  let job = not_so "job:take" (D.take (D.person w "holder") taken) in
  ended "the job somebody would take" job;
  Check.equal "it, as it is announced" job
    (D.announced w taken "as failed" (revision_is (revision_of job)));
  let claimed = asked () in
  let next =
    mark creator
      [
        motivation "tagging";
        ("schemaId", str "irac");
        ("categories", `List [ str "Issue" ]);
      ]
  in
  Check.equal "the job a claim is given" (str next)
    (str (D.claimed (D.worker w "tagger") [ D.marks "tagging" ]).id);
  ended "the job a claim came to" (D.status_of creator claimed)

let tests implementations =
  with_dispatcher implementations "the Archivist does not answer"
    (List.map
       (fun (what, made) ->
         case
           (Printf.sprintf
              "%s is refused before its sender gives up, changes nothing, and \
               is so when it is sent again"
              what)
           (not_answered made))
       requests
    @ [
        case "each of several at once is refused as soon" several_at_once;
        case "nor is one that is not there" while_it_is_away;
      ])
  @ with_dispatcher implementations "the Archivist cannot write the event"
      (List.map
         (fun (what, made) ->
           case
             (Printf.sprintf
                "%s is refused in its words, changes nothing, and is so when \
                 it is sent again"
                what)
             (not_written made))
         requests
      @ [
          case
            "a job that cannot be recorded is passed over while one asked for \
             before then waits, and then has its place again"
            keeps_nobody_from_the_rest;
        ])
  @ with_dispatcher implementations
      "the event is written, and the dispatcher is not told"
      (List.map
         (fun (what, made) ->
           case
             (Printf.sprintf
                "of %s: the job waits still, and whoever takes it is in the \
                 attempt after"
                what)
             (assigned_unheard made))
         assignments
      @ List.map
          (fun (what, made) ->
            case
              (Printf.sprintf
                 "of %s: it is so when it is sent again, by the event that is \
                  there"
                 what)
              (written_unheard made))
          others
      @ [
          case "a failure that is tried again is counted once" failed_unheard;
          case
            "an end that its holder then says otherwise stands as the log has \
             it"
            another_end_unheard;
          case "a stop is heard of from the log when its holder lets go"
            let_go_after_a_stop_unheard;
        ])
  @ with_dispatcher implementations "the Archivist has no such resource"
      [
        case
          "fails the job in its words, when somebody would take it and when a \
           claim comes to it, which is given the next"
          no_such_resource;
      ]
