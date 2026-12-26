(* What a claim passes over (JOBS.md § What a claim passes over): a mark job,
   while a job that makes its resource's text is open. The queue knows of it by
   its own records alone, so no case has anything in the record. *)

open Xynolog_conformance
open Support
open Case

let marks = D.marks "highlighting"
let texts = D.texts "application/pdf"

(* A person's mark job on [resource_id]: who asked, and its id. *)
let on w resource_id =
  let asker = D.person w "asker" in
  (asker, mark ~resource_id asker [ motivation "highlighting" ])

(* [job_id] waits, as a pending job no claim is given. *)
let passed_over w job_id =
  D.settle ();
  is_job "the job that waits" "pending"
    (D.status_of (D.person w "reader") job_id);
  declined "a claim for the jobs like it"
    (D.claim (D.worker w "marker") [ marks ])

(* It does, and no worker was woken for it. *)
let kept_back w job_id =
  passed_over w job_id;
  Check.equal "the times workers were woken for it" (`Int 0)
    (`Int (List.length (D.wake_ups w job_id)))

(* A worker is woken for [job_id] at once, and given it. The clock's next tick is
   a minute away. *)
let let_go w job_id =
  ignore (D.woken w job_id : Bus_stream.frame);
  let worker = D.worker w "marker" in
  let job = D.claimed worker [ marks ] in
  Check.equal "the job claimed" (str job_id) (str (D.id_of job));
  D.complete worker (D.ref_of job)

(* A worker takes the text's job [id]. *)
let taken w id =
  let worker = D.worker w "reader" in
  let job = D.claimed worker [ texts ] in
  Check.equal "the text's job claimed" (str id) (str (D.id_of job));
  (worker, D.ref_of job)

let added = `Assoc [ ("anchoredText", str "added") ]

(* A resource whose text is being made, by a rule's job, and a mark job on it
   that waits: the text's job, and the mark job. *)
let waiting w =
  let resource_id = D.resource_id () in
  let text = asked_by_a_rule w ~resource_id in
  let _, job_id = on w resource_id in
  kept_back w job_id;
  (text, job_id)

(* ── How long it waits ─────────────────────────────────────────────── *)

let until_it_completes w =
  let text, job_id = waiting w in
  let worker, ref = taken w text in
  kept_back w job_id;
  D.complete worker ref ~result:added;
  let_go w job_id

let until_it_fails w =
  let text, job_id = waiting w in
  let worker, ref = taken w text in
  D.fail worker ref "the file is no PDF"
    ~extra:[ ("failureClass", str "deterministic") ];
  let_go w job_id

let while_it_is_put_back w =
  let text, job_id = waiting w in
  let worker, ref = taken w text in
  D.fail worker ref "the engine is busy"
    ~extra:[ ("failureClass", str "transient") ];
  ignore
    (D.until_status worker text "the text's job to be put back" "pending"
      : Yojson.Safe.t);
  kept_back w job_id;
  let worker, ref = taken w text in
  D.complete worker ref ~result:added;
  let_go w job_id

let until_it_is_cancelled w =
  let text, job_id = waiting w in
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request (D.person w "other") (named text)));
  let_go w job_id

let until_it_is_asked_to_stop w =
  let text, job_id = waiting w in
  ignore (taken w text : D.client * D.job_ref);
  Check.that "the request to stop is accepted"
    (D.cancelled (D.cancel_request (D.person w "other") (named text)));
  let_go w job_id

(* A resource with two texts in a worker's hands, a rule's and then one of other
   bytes that somebody asked for, and a mark job on it that waits: what ends the
   first, what ends the last, and the mark job. *)
let waiting_beside_two w =
  let resource_id = D.resource_id () in
  let first = taken w (asked_by_a_rule w ~resource_id) in
  let last =
    taken w
      (D.created ~resource_id (D.person w "owner") "yield"
         (D.text_of_a_pdf ~checksum:(String.make 64 'd') ()))
  in
  let _, job_id = on w resource_id in
  kept_back w job_id;
  let completes (worker, ref) () = D.complete worker ref ~result:added in
  (completes first, completes last, job_id)

let for_the_last_of_two w =
  let first_ends, last_ends, job_id = waiting_beside_two w in
  first_ends ();
  kept_back w job_id;
  last_ends ();
  let_go w job_id

let not_for_the_first_of_two w =
  let _, last_ends, job_id = waiting_beside_two w in
  last_ends ();
  let_go w job_id

(* ── What it waits for, and what not ───────────────────────────────── *)

(* Whoever asked for the text, and though the mark job was there before it. *)
let asked_for_later w =
  let resource_id = D.resource_id () in
  let asker, job_id = on w resource_id in
  ignore (D.woken w job_id : Bus_stream.frame);
  let text = D.created ~resource_id asker "yield" (D.text_of_a_pdf ()) in
  passed_over w job_id;
  let worker, ref = taken w text in
  D.complete worker ref ~result:added;
  ignore (D.woken ~n:2 w job_id : Bus_stream.frame);
  Check.equal "the job claimed" (str job_id)
    (str (D.id_of (D.claimed (D.worker w "marker") [ marks ])))

let replaces w =
  let resource_id = D.resource_id () in
  ignore
    (D.created ~resource_id (D.person w "owner") "yield"
       (D.text_of_a_pdf ~extra:[ ("replaces", str (String.make 64 'e')) ] ())
      : string);
  let _, job_id = on w resource_id in
  let_go w job_id

let others_do_not w =
  let resource_id = D.resource_id () in
  ignore (asked_by_a_rule w : string);
  ignore
    (D.created (D.person w "owner") "yield" (D.generation resource_id) : string);
  let _, job_id = on w resource_id in
  let_go w job_id

let generations_do_not_wait w =
  let resource_id = D.resource_id () in
  ignore (asked_by_a_rule w ~resource_id : string);
  let id = D.created (D.person w "owner") "yield" (D.generation resource_id) in
  ignore (D.woken w id : Bus_stream.frame);
  Check.equal "the job claimed" (str id)
    (str (D.id_of (D.claimed (D.worker w "generator") [ D.yields ])))

(* ── A job like any other meanwhile ────────────────────────────────── *)

let listed_and_cancelled w =
  let resource_id = D.resource_id () in
  ignore (asked_by_a_rule w ~resource_id : string);
  let asker, job_id = on w resource_id in
  is_job "the job, as it is announced" "pending"
    (D.announced w job_id "as it waits" (Fun.const true));
  let ids =
    List.map D.id_of
      (Check.list (D.listed ~resource_id asker ~limit:10) [ "jobs" ])
  in
  Check.that "the job that waits is listed" (List.mem job_id ids);
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request asker (named job_id)));
  concluded w job_id
    [ ("outcome", str "cancelled"); ("requester", str asker.did) ]

let after_a_restart w =
  let text, job_id = waiting w in
  D.restart_dispatcher w;
  kept_back w job_id;
  let worker, ref = taken w text in
  D.complete worker ref ~result:added;
  let_go w job_id

let nobody_woken_at_a_tick w =
  let text, job_id = waiting w in
  ignore (D.woken ~n:4 w text : Bus_stream.frame);
  kept_back w job_id

let tests implementations =
  with_dispatcher implementations "what a claim passes over"
    [
      case
        "passes over a mark job while its resource's text waits to be made and \
         while a worker makes it, and wakes a worker as soon as it is"
        until_it_completes;
      case "lets it go when the text's job fails for good" until_it_fails;
      case "goes on passing over it when the text's job is put back"
        while_it_is_put_back;
      case "lets it go when the text's job is cancelled" until_it_is_cancelled;
      case "lets it go when the text's worker is asked to stop"
        until_it_is_asked_to_stop;
      case "passes over it until the last asked for of two texts is made"
        for_the_last_of_two;
      case "lets it go then, though a worker has the first still"
        not_for_the_first_of_two;
      case
        "passes over it for a text that somebody asks for after it, and wakes \
         a worker for it again"
        asked_for_later;
      case "does not for a text that is to replace one" replaces;
      case
        "does not for another resource's text, nor for a job that makes \
         another resource of this one"
        others_do_not;
      case "passes over no job that makes a resource" generations_do_not_wait;
      case "announces, lists and cancels one that waits as any other"
        listed_and_cancelled;
      case "passes over it after a restart as well" after_a_restart;
    ]
  @ with_dispatcher implementations
      ~timing:[ ("tickMs", 500) ]
      "the tick, and what a claim passes over"
      [
        case "wakes nobody at a tick for a job that waits for a text"
          nobody_woken_at_a_tick;
      ]
