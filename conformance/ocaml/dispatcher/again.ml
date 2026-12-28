(* What is asked for twice is so once (JOBS.md § What is asked for twice is so
   once): whoever has no answer sends the same again, is answered as the first
   would have been, and changes nothing; a job that waits is announced again. *)

open Xynolog_conformance
open Support
open Case

(* [send] says again what was answered with [job]: it is so, the job is as it
   was, and the log has no more of it. *)
let the_same w what job send =
  let id = D.id_of job in
  let events = event_types w job in
  let heard = List.length (D.announcements w id) in
  Check.equal
    ("the job, as " ^ what ^ " said again is answered")
    job
    (D.must_accept what (send ()));
  Check.equal "the job, by its status" job
    (D.status_of (D.person w "reader") id);
  log_is w job events;
  if D.status_word job = "pending" then
    Check.equal "the job, which is announced again" job
      (D.announced_again w id ~before:heard)

(* An attempt's end, said twice. *)
let end_said_twice ?(job = D.highlighting) ?made ?(stop = false) outcome members
    w =
  let r = D.running ~job w in
  Option.iter (fun made -> D.makes w r.held.id made) made;
  if stop then ignore (D.stopped r.creator r.held.id : Yojson.Safe.t);
  let send () = D.settle r.held outcome members in
  let ended = D.must_accept "job:settle" (send ()) in
  ignore
    (D.announced w r.held.id "as it stands" (revision_is (revision_of ended))
      : Yojson.Safe.t);
  the_same w "job:settle" ended send

let error = [ ("error", str "the model timed out") ]
let for_good = ("failureClass", str "deterministic") :: error

(* Once the job is another's: the answer is that the attempt is over as they
   said, and that attempt is no more than the last. *)
let end_said_once_another_has_it (outcome, members) w =
  let r = D.running w in
  let send () = D.settle r.held outcome members in
  ignore (D.must_accept "job:settle" (send ()) : Yojson.Safe.t);
  let next = D.taken ~last_attempt:1 (D.person w "next") r.held.id in
  the_same w "job:settle" next.job send;
  is_job "the job its next holder ended" "complete" (D.complete next)

(* An attempt that is over is over for its holder, and as they ended it: nobody
   else ended it, and it ended no other way. *)
let end_said_otherwise ?(stop_after = false) (outcome, members) w =
  let r = D.running w in
  let ended = D.must_accept "job:settle" (D.settle r.held outcome members) in
  let job = if stop_after then D.stopped r.creator r.held.id else ended in
  let events = event_types w job in
  let other = D.person w "other" in
  List.iter
    (fun (said, members) ->
      let not_so_by by =
        Check.equal
          ("the job, as it is answered that it is not " ^ said)
          job
          (not_so "job:settle" (D.settle ~by r.held said members))
      in
      not_so_by other;
      if said <> outcome then not_so_by r.held.holder)
    [ ("completed", []); ("failed", error); ("released", []) ];
  unchanged w r.creator job;
  log_is w job events;
  Check.equal "the job, as its holder says its end again" job
    (D.must_accept "job:settle" (D.settle r.held outcome members))

let end_said_at_once w =
  let r = D.running w in
  let answers =
    Eio.Fiber.List.map
      (fun () -> D.settle r.held "completed" [ ("result", counts) ])
      (List.init 4 (Fun.const ()))
  in
  let jobs = List.map (D.must_accept "job:settle") answers in
  List.iter (Check.equal "the job, as each is answered" (List.hd jobs)) jobs;
  log_is w (List.hd jobs) [ "job:assigned"; "job:completed" ]

let stop_said_twice w =
  let first = D.person w "first" and second = D.person w "second" in
  let waited = cancelled_job ~resource_id:(D.resource_id ()) first in
  let r = D.running w in
  let stopping = D.stopped first r.held.id in
  List.iter
    (fun job ->
      List.iter
        (fun c ->
          the_same w "job:cancel-requested" job (fun () ->
              D.stop c (D.id_of job)))
        [ first; second ])
    [ waited; stopping ]

(* An ask said again under its key, and one of its asker's that says another
   thing under it. *)
let ask_said_twice w =
  let creator = D.person w "creator" in
  let key = Fresh.uuid () and resource_id = D.resource_id () in
  let ask motivation_ () =
    D.create ~key ~resource_id creator "mark"
      (`Assoc [ motivation motivation_ ])
  in
  let same job =
    List.iter
      (fun send ->
        let heard = List.length (D.announcements w (D.id_of job)) in
        let answer = send () in
        if not answer.D.ok then D.refused_with "job:create" answer;
        Check.equal "the job, as the ask said again is answered" job
          (D.response answer []);
        if D.status_word job = "pending" then
          Check.equal "the job, which is announced again" job
            (D.announced_again w (D.id_of job) ~before:heard))
      [ ask "commenting"; ask "assessing" ];
    Check.equal "how many jobs the resource has" (`Int 1)
      (Check.at (D.listed ~resource_id creator ~limit:10) [ "total" ])
  in
  let asked = D.response (ask "commenting" ()) [] in
  ignore
    (D.announced w (D.id_of asked) "as it was asked for" (revision_is 1)
      : Yojson.Safe.t);
  same asked;
  let held = D.claimed (D.worker w "worker") [ D.marks "commenting" ] in
  Check.equal "the job claimed" (str (D.id_of asked)) (str held.id);
  same held.job;
  same (D.complete ~result:counts held)

let ask_said_at_once w =
  let creator = D.person w "creator" in
  let key = Fresh.uuid () and resource_id = D.resource_id () in
  let jobs =
    Eio.Fiber.List.map
      (fun () ->
        D.asked_for ~key ~resource_id creator "mark"
          (`Assoc [ motivation "commenting" ]))
      (List.init 4 (Fun.const ()))
  in
  List.iter (Check.equal "the job, as each is answered" (List.hd jobs)) jobs;
  Check.equal "how many jobs the resource has" (`Int 1)
    (Check.at (D.listed ~resource_id creator ~limit:10) [ "total" ])

(* The queue has lost the job, and the log has not. *)
let ask_of_what_is_done w =
  let creator = D.person w "creator" in
  let key = Fresh.uuid () and resource_id = D.resource_id () in
  let ask () =
    D.asked_for ~key ~resource_id creator "mark"
      (`Assoc [ motivation "commenting" ])
  in
  let asked = ask () in
  let holder = D.person w "holder" in
  let held = D.taken holder (D.id_of asked) in
  D.makes w held.id (annotations 2);
  ignore (D.complete held : Yojson.Safe.t);
  D.with_a_new_queue w;
  let again = ask () in
  Check.equal "its id" (str held.id) (str (D.id_of again));
  is_job "the job asked for again" "pending" again;
  declined (D.claim (D.worker w "worker") [ D.marks "commenting" ]);
  let ended = D.status_of creator held.id in
  is_job "the job, once somebody would take it" "complete" ended;
  Check.matching "it, as the log has it"
    [ ("attempt", `Int 1); ("holder", str holder.did); ("made", annotations 2) ]
    ended;
  Check.equal "it, as it is announced" ended
    (D.announced w held.id "complete" (fun job ->
         D.status_word job = "complete" && revision_of job = revision_of ended));
  Check.equal "it, as somebody who would take it is told" ended
    (not_so "job:take" (D.take holder held.id));
  log_is w ended [ "job:assigned"; "job:completed" ]

let tests implementations =
  with_dispatcher implementations "an end that is said twice"
    [
      case "is so once: the work is done"
        (end_said_twice "completed" [ ("result", counts) ]);
      case "is so once: it failed, and the job waits again"
        (end_said_twice "failed" error);
      case "is so once: it failed for good" (end_said_twice "failed" for_good);
      case "is so once: the job was given back" (end_said_twice "released" []);
      case "is so once: it was let go of after a stop"
        (end_said_twice ~stop:true "released" []);
      case "is so once: it was given back once its resource was made"
        (end_said_twice ~job:D.Yield ~made:(a_resource ()) "released" []);
      case "is so still when somebody else has the job: it failed"
        (end_said_once_another_has_it ("failed", error));
      case "is so still when somebody else has the job: it was given back"
        (end_said_once_another_has_it ("released", []));
      case "is recorded once, though its copies come at once" end_said_at_once;
    ]
  @ with_dispatcher implementations
      "an end that is said by somebody else, or as another"
      [
        case "is not so: the work is done"
          (end_said_otherwise ("completed", []));
        case "is not so: it failed, and the job waits again"
          (end_said_otherwise ("failed", error));
        case "is not so: it failed for good"
          (end_said_otherwise ("failed", for_good));
        case "is not so: the job was given back"
          (end_said_otherwise ("released", []));
        case "is not so: it failed, and the job was stopped as it waited"
          (end_said_otherwise ~stop_after:true ("failed", error));
        case "is not so: the job was given back, and was stopped as it waited"
          (end_said_otherwise ~stop_after:true ("released", []));
      ]
  @ with_dispatcher implementations "a stop that is asked for twice"
      [
        case
          "is so once, by whoever asked first, of a job that waited and of one \
           that is held"
          stop_said_twice;
      ]
  @ with_dispatcher implementations "an ask that is said twice"
      [
        case
          "is one job, however it stands by then, also when it asks for \
           another thing under the same key"
          ask_said_twice;
        case "is one job when its copies come at once" ask_said_at_once;
        case
          "is not done again when the queue has forgotten the job: it waits \
           until a claim comes to it, and then stands as the log has it"
          ask_of_what_is_done;
      ]
