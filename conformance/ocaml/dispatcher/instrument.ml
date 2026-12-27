(* What somebody did a thing to a job with, by their own word (JOBS.md): the
   dispatcher has it recorded with the event, whose sender is itself
   (ARCHIVIST.md § A job). *)

open Xynolog_conformance
open Support
open Case

type scene = {
  creator : D.client;
  holder : D.client;
  worker : D.client;
  id : string;  (** The worker of [worker]'s account, which takes [marks]. *)
  job : string;  (** One that no worker here takes, which waits. *)
}

let marks = "highlighting"
let of_it s members = ("jobId", str s.job) :: members

(* Each request that may say what it was made with, in the order they are made:
   who makes it, what it says, and the type of the event it adds. *)
let requests =
  [
    ( "job:take",
      (fun s -> s.holder),
      (fun s -> of_it s [ ("lastAttempt", `Int 0) ]),
      "job:assigned" );
    ( "job:cancel-requested",
      (fun s -> s.creator),
      (fun s -> of_it s []),
      "job:cancel-accepted" );
    ( "job:settle",
      (fun s -> s.holder),
      (fun s -> of_it s [ ("attempt", `Int 1); ("outcome", str "released") ]),
      "job:cancelled" );
    ( "job:claim",
      (fun s -> s.worker),
      (fun s -> [ ("worker", str s.id) ]),
      "job:assigned" );
  ]

(* Every request of the dispatcher's that says what it was made with here,
   which harness-test holds to those that may. *)
let channels = List.map (fun (channel, _, _, _) -> channel) requests

let recorded_with_each w =
  let creator = D.person w "creator" and worker = D.worker w "marker" in
  let id = Fresh.uuid () in
  ignore
    (D.registered worker [ D.entry ~id [ D.marks marks ] ] : Yojson.Safe.t list);
  let job = mark creator [ motivation "commenting" ] in
  ignore (mark creator [ motivation marks ] : string);
  let scene = { creator; holder = D.person w "holder"; worker; id; job } in
  List.iter
    (fun (channel, sender, members, type_) ->
      (* Each says it was made with a thing of its own name. *)
      let said = ("instrument", `List [ `Assoc [ ("name", str channel) ] ]) in
      let answer =
        D.request (sender scene) channel (`Assoc (said :: members scene))
      in
      last_event w (D.job_in answer) type_ [ said ])
    requests

let tests implementations =
  with_dispatcher implementations "what it was done with"
    [
      case
        "is recorded with the event, for each request that may say what it was \
         made with"
        recorded_with_each;
    ]
