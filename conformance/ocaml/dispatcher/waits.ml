(* What a claim passes over (JOBS.md § What a claim passes over): a mark job,
   while a job that makes its resource's text is open. The queue knows of it by
   its own records alone, so no case has a resource in the record. *)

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
  is_job "the job that waits" "pending"
    (D.status_of (D.person w "reader") job_id);
  declined (D.claim (D.worker w "marker") [ marks ])

(* How many times it has been announced so far. *)
let heard w job_id = List.length (D.announcements w job_id)

(* It is announced once more than [before] times, which wakes a worker, who is
   given it. *)
let let_go w job_id ~before =
  is_job "the job, as it is announced again" "pending"
    (D.announced_again w job_id ~before);
  let held = D.claimed (D.worker w "marker") [ marks ] in
  Check.equal "the job claimed" (str job_id) (str held.id);
  ignore (D.complete held : Yojson.Safe.t)

(* A worker is given the text's job [id]. *)
let text_claimed w id =
  let held = D.claimed (D.worker w "reader") [ texts ] in
  Check.equal "the text's job claimed" (str id) (str held.id);
  held

let read (held : D.held) =
  ignore (D.complete ~result:added held : Yojson.Safe.t)

(* A resource whose text is being made, by a rule's job, and a mark job on it
   that waits: the text's job, the mark job, and how often that was announced. *)
let waiting w =
  let resource_id = D.resource_id () in
  let text = asked_by_a_rule w ~resource_id in
  let _, job_id = on w resource_id in
  ignore
    (D.announced w job_id "as it was asked for" (revision_is 1) : Yojson.Safe.t);
  passed_over w job_id;
  (text, job_id, heard w job_id)

(* ── How long it waits ─────────────────────────────────────────────── *)

let until_it_completes w =
  let text, job_id, before = waiting w in
  let held = text_claimed w text in
  passed_over w job_id;
  D.pause ();
  Check.equal "the times it was announced while it waits" (`Int before)
    (`Int (heard w job_id));
  read held;
  let_go w job_id ~before

let until_it_fails w =
  let text, job_id, before = waiting w in
  ignore
    (D.fail (text_claimed w text) "the file is no PDF"
       ~extra:[ ("failureClass", str "deterministic") ]
      : Yojson.Safe.t);
  let_go w job_id ~before

(* It was given back, or failed and is tried again: a job that waits as well. *)
let while_it_waits_again ends w =
  let text, job_id, before = waiting w in
  is_job "the text's job" "pending" (ends (text_claimed w text));
  passed_over w job_id;
  read (text_claimed w text);
  let_go w job_id ~before

let until_it_is_cancelled w =
  let text, job_id, before = waiting w in
  ignore (D.stopped (D.person w "other") text : Yojson.Safe.t);
  let_go w job_id ~before

let until_it_is_asked_to_stop w =
  let text, job_id, before = waiting w in
  ignore (text_claimed w text : D.held);
  ignore (D.stopped (D.person w "other") text : Yojson.Safe.t);
  let_go w job_id ~before

let until_a_person_takes_it w =
  let text, job_id, before = waiting w in
  ignore (D.taken (D.person w "reads-by-hand") text : D.held);
  let_go w job_id ~before

(* A resource with two texts in a worker's hands, a rule's and then one of other
   bytes that somebody asked for, and a mark job on it that waits: the first, the
   last, and the mark job. *)
let waiting_beside_two w =
  let resource_id = D.resource_id () in
  let first = text_claimed w (asked_by_a_rule w ~resource_id) in
  let last =
    text_claimed w
      (D.created ~resource_id (D.person w "owner") "yield"
         (D.text_of_a_pdf ~checksum:(String.make 64 'd') ()))
  in
  let _, job_id = on w resource_id in
  ignore
    (D.announced w job_id "as it was asked for" (revision_is 1) : Yojson.Safe.t);
  passed_over w job_id;
  (first, last, job_id)

let for_the_last_of_two w =
  let first, last, job_id = waiting_beside_two w in
  read first;
  passed_over w job_id;
  let before = heard w job_id in
  read last;
  let_go w job_id ~before

let not_for_the_first_of_two w =
  let _, last, job_id = waiting_beside_two w in
  let before = heard w job_id in
  read last;
  let_go w job_id ~before

(* ── What it waits for, and what not ───────────────────────────────── *)

(* Whoever asked for the text, and though the mark job was there before it. *)
let asked_for_later w =
  let resource_id = D.resource_id () in
  let asker, job_id = on w resource_id in
  ignore
    (D.announced w job_id "as it was asked for" (revision_is 1) : Yojson.Safe.t);
  let text = D.created ~resource_id asker "yield" (D.text_of_a_pdf ()) in
  passed_over w job_id;
  let before = heard w job_id in
  read (text_claimed w text);
  let_go w job_id ~before

(* The id that the resource made for a job has, which comes from the job's
   (ARCHIVIST.md § Resources). *)
let id_of_what_it_makes job_id =
  String.sub
    (Record_standin.sha256 (Yojson.Safe.to_string (`List [ str job_id ])))
    0 32

(* A job that makes a file of [media_type], in the hands of whoever [holds] it,
   and a mark job on what it makes: the job held, and the mark job. *)
let on_what_is_being_made w media_type holds =
  let making =
    D.created (D.person w "owner") "yield"
      (D.generation (D.resource_id ())
         ~extra:[ ("outputMediaType", str media_type) ])
  in
  let held = holds making in
  let _, job_id = on w (id_of_what_it_makes making) in
  ignore
    (D.announced w job_id "as it was asked for" (revision_is 1) : Yojson.Safe.t);
  (held, job_id)

let by_a_worker w making =
  let held = D.claimed (D.worker w "generator") [ D.yields ] in
  Check.equal "the job claimed" (str making) (str held.D.id);
  held

let for_its_maker w =
  let held, job_id =
    on_what_is_being_made w "application/pdf" (by_a_worker w)
  in
  passed_over w job_id;
  let before = heard w job_id in
  ignore (D.complete ~result:written held : Yojson.Safe.t);
  let_go w job_id ~before

let given_at_once w job_id =
  Check.equal "the job claimed" (str job_id)
    (str (D.claimed (D.worker w "marker") [ marks ]).id)

let not_for_its_maker (media_type, holds) w =
  let _, job_id = on_what_is_being_made w media_type (holds w) in
  given_at_once w job_id

let by_a_person w making = D.taken (D.person w "writes-by-hand") making

let asked_of_a_person w =
  let resource_id = D.resource_id () in
  let named = D.person w "named" in
  ignore
    (D.created ~asked_of:named.did ~resource_id (D.person w "owner") "yield"
       (D.text_of_a_pdf ())
      : string);
  let _, job_id = on w resource_id in
  given_at_once w job_id

let replaces w =
  let resource_id = D.resource_id () in
  ignore
    (D.created ~resource_id (D.person w "owner") "yield"
       (D.text_of_a_pdf ~extra:[ ("replaces", str (String.make 64 'e')) ] ())
      : string);
  let _, job_id = on w resource_id in
  given_at_once w job_id

let others_do_not w =
  let resource_id = D.resource_id () in
  ignore (asked_by_a_rule w : string);
  ignore
    (D.created (D.person w "owner") "yield" (D.generation resource_id) : string);
  let _, job_id = on w resource_id in
  given_at_once w job_id

let generations_do_not_wait w =
  let resource_id = D.resource_id () in
  ignore (asked_by_a_rule w ~resource_id : string);
  let id = D.created (D.person w "owner") "yield" (D.generation resource_id) in
  Check.equal "the job claimed" (str id)
    (str (D.claimed (D.worker w "generator") [ D.yields ]).id)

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
  is_job "the job, stopped as it waits" "cancelled" (D.stopped asker job_id)

let after_a_restart w =
  let text, job_id, _ = waiting w in
  D.restart_dispatcher w;
  passed_over w job_id;
  let held = text_claimed w text in
  let before = heard w job_id in
  read held;
  let_go w job_id ~before

let tests implementations =
  with_dispatcher implementations "what a claim passes over"
    [
      case
        "passes over a mark job while its resource's text waits to be made and \
         while a worker makes it, and announces it again as soon as it is"
        until_it_completes;
      case "lets it go when the text's job fails for good" until_it_fails;
      case "goes on passing over it when the text's job is to be tried again"
        (while_it_waits_again (fun held ->
             D.fail held "the engine is busy"
               ~extra:[ ("failureClass", str "transient") ]));
      case "goes on passing over it when the text's job was given back"
        (while_it_waits_again (fun held -> D.release held));
      case "lets it go when the text's job is cancelled" until_it_is_cancelled;
      case "lets it go when the text's worker is asked to stop"
        until_it_is_asked_to_stop;
      case "lets it go when somebody takes the text's job by its id"
        until_a_person_takes_it;
      case "passes over it until the last asked for of two texts is made"
        for_the_last_of_two;
      case "lets it go then, though a worker has the first still"
        not_for_the_first_of_two;
      case
        "passes over it for a text that somebody asks for after it, and \
         announces it again when that is made"
        asked_for_later;
      case
        "passes over one on a resource whose maker is still at work, where the \
         file it makes has no text of its own"
        for_its_maker;
      case "does not where that file is text"
        (not_for_its_maker ("text/markdown", by_a_worker));
      case "does not while a person makes the resource"
        (not_for_its_maker ("application/pdf", by_a_person));
      case "does not for a text that was asked of somebody by name"
        asked_of_a_person;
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
