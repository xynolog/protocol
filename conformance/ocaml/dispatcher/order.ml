(* In what order pending jobs are handed out (JOBS.md § In what order): what was
   asked of the claiming account by name, what people asked for as they asked for
   it, then what a rule asked for, the newest first; and a text that another job
   waits for in that job's place. *)

open Xynolog_conformance
open Support
open Case

let texts = D.texts "application/pdf"

(* The next job a claim for texts is given. *)
let next worker = D.claimed worker [ texts ]

(* A job for a text that [c] asks for: its id. *)
let asked_by c =
  D.created ~resource_id:(D.resource_id ()) c "yield" (D.text_of_a_pdf ())

let handed_out_as what worker expected =
  Check.equal what (units expected)
    (units (List.map (fun _ -> (next worker).id) expected))

(* Two jobs of a rule's, and two that people asked for after them, in the order
   they are to be handed out. *)
let waiting w =
  let older = asked_by_a_rule w in
  let newer = asked_by_a_rule w in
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
  Check.equal "the first job" (str first) (str held.id);
  ignore (D.fail held "it broke" : Yojson.Safe.t);
  handed_out_as "the jobs, as they are handed out" worker [ first; second ]

(* Its turn is the asker's, and it is still the owner's. *)
let in_the_place_of_who_waits w =
  let owner = D.person w "owner" in
  let resource_id = D.resource_id () in
  let older = asked_by_a_rule w ~resource_id ~requester:owner.did in
  let newer = asked_by_a_rule w in
  let first = asked_by (D.person w "one") in
  let waits =
    mark ~resource_id (D.person w "asker") [ motivation "highlighting" ]
  in
  let last = asked_by (D.person w "another") in
  handed_out_as "the jobs, as they are handed out" (D.worker w "reader")
    [ first; older; last; newer ];
  Check.equal "the job that waits" (str "pending")
    (str (D.status_now owner waits));
  let theirs who =
    [ (who, str owner.did); ("rule", str (Rule_jobs.name ())) ]
  in
  let text = D.status_of owner older in
  last_event w text "job:assigned" (theirs "requester");
  Check.matching "the text's job" (theirs "userId")
    (Check.at text [ "metadata" ])

let once_nobody_waits w =
  let asker = D.person w "asker" in
  let resource_id = D.resource_id () in
  let older = asked_by_a_rule w ~resource_id in
  let newer = asked_by_a_rule w in
  let waits = mark ~resource_id asker [ motivation "highlighting" ] in
  ignore (D.stopped asker waits : Yojson.Safe.t);
  handed_out_as "the jobs, as they are handed out" (D.worker w "reader")
    [ newer; older ]

(* What is asked of somebody by name is theirs before anything else, and no
   other claim is given it. *)
let by_name_first w =
  let asker = D.person w "asker" in
  let named = D.worker w "named" and other = D.worker w "other" in
  let asked ?asked_of () =
    D.created ?asked_of ~resource_id:(D.resource_id ()) asker "yield"
      (D.text_of_a_pdf ())
  in
  let anybodys = asked () in
  let first = asked ~asked_of:named.did () in
  let second = asked ~asked_of:named.did () in
  let later = asked () in
  handed_out_as "the jobs, as another is given them" other [ anybodys ];
  handed_out_as "the jobs, as they are given them" named
    [ first; second; later ]

let tests implementations =
  with_dispatcher implementations "the order of a claim"
    [
      case
        "hands out what people asked for first, as they asked for it, and then \
         what a rule asked for, the newest first"
        people_first;
      case
        "hands out what was asked of the claiming account by name before that, \
         as it was asked for"
        by_name_first;
      case "hands them out in the same order after a restart" after_a_restart;
      case "gives a job that is tried again its old place" keeps_its_place;
      case
        "hands out a text that somebody's job waits for where that job stands, \
         and still for whom it was asked"
        in_the_place_of_who_waits;
      case "hands it out in its own place again once nobody waits for it"
        once_nobody_waits;
    ]
