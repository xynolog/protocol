(* What somebody did a thing to a job with, by their own word (JOBS.md): the
   dispatcher has it recorded with the event, whose sender is itself
   (ARCHIVIST.md § A job). *)

open Xynolog_conformance
open Support
open Case

let by_the_dispatcher channel =
  match (Protocol.operation_for channel).answered_by with
  | Dispatcher -> true
  | _ -> false

let said channel = ("instrument", `List [ `Assoc [ ("name", str channel) ] ])

(* Each says it was sent with a thing of its own name. *)
let recorded_with_each w =
  let creator = D.person w "creator" and holder = D.person w "holder" in
  let sent = ref [] in
  let ask client channel members =
    sent := channel :: !sent;
    D.request client channel (`Assoc (said channel :: members))
  in
  let accepted client channel members type_ =
    let job = D.must_accept channel (ask client channel members) in
    last_event w job type_ [ said channel ]
  in
  let of_it = ("jobId", str (mark creator [ motivation "commenting" ])) in
  accepted holder "job:take" [ of_it; ("lastAttempt", `Int 0) ] "job:assigned";
  accepted creator "job:cancel-requested" [ of_it ] "job:cancel-accepted";
  accepted holder "job:settle"
    [ of_it; ("attempt", `Int 1); ("outcome", str "released") ]
    "job:cancelled";
  let worker = D.worker w "marker" and id = Fresh.uuid () in
  ignore
    (D.registered worker [ D.entry ~id [ D.marks "highlighting" ] ]
      : Yojson.Safe.t list);
  ignore (mark creator [ motivation "highlighting" ] : string);
  let held = D.given worker (ask worker "job:claim" [ ("worker", str id) ]) in
  last_event w held.job "job:assigned" [ said "job:claim" ];
  Check.equal "the requests that may say what they were made with"
    (sorted
       (units
          (List.filter by_the_dispatcher
             (Protocol.tables ()).bus_registry.instrument.takes)))
    (sorted (units !sent))

let tests implementations =
  with_dispatcher implementations "what it was done with"
    [
      case
        "is recorded with the event, for each request that may say what it was \
         made with"
        recorded_with_each;
    ]
