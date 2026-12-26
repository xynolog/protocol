(* In what order pending jobs are handed out (JOBS.md § In what order): what
   people asked for as they asked for it, then what a rule asked for, the
   newest first. *)

open Xynolog_conformance
open Support
open Case

let texts = D.texts "application/pdf"

(* The next job a claim for texts is given. *)
let next worker = D.claimed worker [ texts ]

(* A job for a text that [c] asks for, of a resource the record does not have:
   its id. *)
let asked_by c =
  D.created ~resource_id:(D.resource_id ()) c "yield" (D.text_of_a_pdf ())

(* A PDF, once the rule has asked for its text: the job's id. *)
let asked_by_the_rule w =
  let pdf = D.recorded w (D.person w "owner") in
  let id = D.rules_job pdf in
  ignore (D.woken w id : Bus_stream.frame);
  id

let handed_out_as what worker expected =
  Check.equal what (units expected)
    (units (List.map (fun _ -> D.id_of (next worker)) expected))

(* Two jobs of the rule's, and two that people asked for after them, in the
   order they are to be handed out. *)
let waiting w =
  let older = asked_by_the_rule w in
  let newer = asked_by_the_rule w in
  let first = asked_by (D.person w "one") in
  let second = asked_by (D.person w "another") in
  [ first; second; newer; older ]

let people_first w =
  let expected = waiting w in
  handed_out_as "the jobs, as they are handed out" (D.worker w "reader")
    expected

let after_a_restart w =
  let expected = waiting w in
  D.restart_dispatcher w;
  handed_out_as "the jobs, as they are handed out" (D.worker w "reader")
    expected

let keeps_its_place w =
  let c = D.person w "one" and worker = D.worker w "reader" in
  let first = asked_by c in
  let second = asked_by c in
  let held = next worker in
  Check.equal "the first job" (str first) (str (D.id_of held));
  D.fail worker (D.ref_of held) "it broke";
  ignore
    (D.until_status c first "the job to be put back" "pending" : Yojson.Safe.t);
  handed_out_as "the jobs, as they are handed out" worker [ first; second ]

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
  let id nth = D.rules_job (List.nth pdfs nth) in
  List.iter
    (fun nth -> ignore (D.woken w (id nth) : Bus_stream.frame))
    [ 0; 1; 2 ];
  handed_out_as "the texts, by how new their resources are"
    (D.worker w "reader")
    [ id 2; id 0; id 1 ]

let tests implementations =
  with_dispatcher implementations "the order of a claim"
    [
      case
        "hands out what people asked for first, as they asked for it, and then \
         what the rule asked for, the newest first"
        people_first;
      case "hands them out in the same order after a restart" after_a_restart;
      case "gives a job that was put back its old place" keeps_its_place;
      case
        "asks for the oldest resource's text first, so that the newest \
         resource's is handed out first"
        oldest_asked_first;
    ]
