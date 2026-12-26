(* Taking a job by its id (JOBS.md § job:take, § Who holds a job): whoever asks
   for a job that waits holds it from then on, if it was asked of nobody by name
   or of them; whoever holds it is given it again; and anybody else is told, by
   the job, why it is not theirs. *)

open Xynolog_conformance
open Support
open Case

let theirs w =
  let creator = D.person w "creator" and holder = D.person w "holder" in
  let job_id = mark creator [ motivation "commenting" ] in
  let answer = D.take holder job_id in
  let job = D.must_accept "job:take" answer in
  is_job "the job taken" "running" job;
  Check.matching "it"
    [ ("attempt", `Int 1); ("holder", str holder.did); ("progress", `Assoc []) ]
    job;
  is_time "when they took it" job [ "startedAt" ];
  is_time "when they were last heard of" job [ "heardAt" ];
  lacks "the job, which no worker claimed" job [ "worker" ];
  lacks "the answer, of a job that has no context" (D.response answer [])
    [ "context" ];
  Check.equal "what was made for it so far" (annotations 0)
    (D.response answer [ "made" ]);
  last_event w job "job:assigned"
    [
      ("attempt", `Int 1);
      ("holder", str holder.did);
      ("requester", str creator.did);
    ];
  Check.equal "the job, as its status is answered" job
    (D.status_of creator job_id)

(* Their own word of what they did it with is recorded with the event. *)
let with_what w =
  let creator = D.person w "creator" and holder = D.person w "holder" in
  let job_id = mark creator [ motivation "commenting" ] in
  let instrument = `List [ `Assoc [ ("name", str "An application") ] ] in
  let answer =
    D.request holder "job:take"
      (`Assoc
         [
           ("jobId", str job_id);
           ("lastAttempt", `Int 0);
           ("instrument", instrument);
         ])
  in
  last_event w
    (D.must_accept "job:take" answer)
    "job:assigned"
    [ ("instrument", instrument) ]

let with_its_context w =
  let creator = D.person w "creator" and holder = D.person w "holder" in
  let params = D.generation (D.resource_id ()) in
  let job_id = D.created creator "yield" params in
  let held = D.taken holder job_id in
  member_is "what they are to make the resource from"
    (Some (Check.at params [ "context" ]))
    held.context;
  lacks "the job" held.job [ "params"; "context" ]

let what_a_claim_passes_over w =
  let creator = D.person w "creator" and holder = D.person w "holder" in
  let resource_id = D.resource_id () in
  ignore (asked_by_a_rule w ~resource_id : string);
  let job_id = mark ~resource_id creator [ motivation "highlighting" ] in
  declined (D.claim (D.worker w "marker") [ D.marks "highlighting" ]);
  ignore (D.taken holder job_id : D.held)

(* Taken again by whoever holds it: the same attempt, whole, and nothing is
   recorded or written. *)
let again w =
  let creator = D.person w "creator" and holder = D.person w "holder" in
  let job_id = D.created creator "yield" (D.generation (D.resource_id ())) in
  let first = D.taken holder job_id in
  let second = D.taken holder job_id in
  Check.equal "the job, taken again" first.job second.job;
  member_is "its context" first.context second.context;
  log_is w first.job [ "job:assigned" ];
  let made = a_resource () in
  D.makes w job_id made;
  ignore (D.stopped creator job_id : Yojson.Safe.t);
  let answer = D.take holder job_id in
  let job = D.must_accept "job:take" answer in
  Check.equal "the attempt it is held in" (`Int 1) (Check.at job [ "attempt" ]);
  Check.equal "who asked for it to stop" (str creator.did)
    (Check.at job [ "cancelRequested"; "by" ]);
  Check.equal "what was made for it so far" made (D.response answer [ "made" ])

let what_a_worker_of_theirs_claimed w =
  let r = D.running w in
  let held = D.taken r.held.holder r.held.id in
  Check.equal "the job, as the worker was given it" r.held.job held.job

let another_holds_it w =
  let r = D.running w in
  let job = not_so "job:take" (D.take (D.person w "late") r.held.id) in
  Check.equal "the job, which says who holds it" r.held.job job;
  log_is w job [ "job:assigned" ]

let one_of_many w =
  let creator = D.person w "creator" in
  let people =
    List.init 5 (fun n -> D.person w (Printf.sprintf "taker-%d" n))
  in
  let job_id = mark creator [ motivation "assessing" ] in
  let answers = Eio.Fiber.List.map (fun c -> D.take c job_id) people in
  let took, late = List.partition D.accepted answers in
  Check.equal "how many hold it" (`Int 1) (`Int (List.length took));
  let holder = Check.at (D.job_in (List.hd took)) [ "holder" ] in
  List.iter
    (fun answer ->
      Check.equal "who holds it, as each that was late is told" holder
        (Check.at (D.job_in answer) [ "holder" ]))
    late;
  log_is w (D.job_in (List.hd took)) [ "job:assigned" ]

let of_somebody_else w =
  let creator = D.person w "creator" in
  let named = D.person w "named" and other = D.person w "other" in
  let job_id =
    D.created ~asked_of:named.did ~resource_id:(D.resource_id ()) creator "mark"
      (`Assoc [ motivation "commenting" ])
  in
  List.iter
    (fun c ->
      let job = not_so "job:take" (D.take c job_id) in
      is_job "the job" "pending" job;
      Check.equal "whom it was asked of" (str named.did)
        (Check.at job [ "metadata"; "askedOf" ]))
    [ other; creator ];
  let held = D.taken named job_id in
  last_event w held.job "job:assigned"
    [ ("holder", str named.did); ("askedOf", str named.did) ]

let one_that_ended w =
  let r = D.running w in
  let ended = D.complete ~result:counts r.held in
  List.iter
    (fun c ->
      Check.equal "the job, which says how it ended" ended
        (not_so "job:take" (D.take ~last_attempt:1 c r.held.id)))
    [ r.held.holder; D.person w "late" ];
  let cancelled = cancelled_job ~resource_id:(D.resource_id ()) r.creator in
  Check.equal "the job that was cancelled as it waited" cancelled
    (not_so "job:take" (D.take r.creator (D.id_of cancelled)))

(* A copy that comes after its sender gave the job back takes nothing: it says
   that nobody had the job before. *)
let late_copy w =
  let creator = D.person w "creator" and holder = D.person w "holder" in
  let job_id = mark creator [ motivation "commenting" ] in
  let first = D.taken holder job_id in
  let back = D.release first in
  is_job "the job given back" "pending" back;
  Check.equal "the job, which the late copy does not take" back
    (not_so "job:take" (D.take holder job_id));
  log_is w back [ "job:assigned"; "job:released" ];
  let second = D.taken ~last_attempt:(last_attempt_of back) holder job_id in
  Check.equal "the attempt after it" (`Int 2) (`Int second.attempt)

let unknown w =
  refused "job:take" "job-not-found"
    (D.take (D.person w "holder") (Fresh.job_id ()))

let without_what_it_knows w =
  let holder = D.person w "holder" in
  List.iter
    (refused_at_door holder "job:take")
    [
      `Assoc [ ("jobId", str (Fresh.job_id ())) ];
      `Assoc [ ("lastAttempt", `Int 0) ];
      `Assoc [ ("jobId", str (Fresh.job_id ())); ("lastAttempt", `Int (-1)) ];
    ]

let tests implementations =
  with_dispatcher implementations "job:take"
    [
      case
        "gives whoever asks a job that waits: they hold it, in its first \
         attempt, and the log says so"
        theirs;
      case "records what they say they took it with" with_what;
      case
        "gives what a resource is to be made from beside the job, to its holder"
        with_its_context;
      case "gives a job that a claim passes over" what_a_claim_passes_over;
      case
        "gives a job again to whoever holds it, whole, also once a stop is \
         asked for, with what was made for it so far, and records nothing"
        again;
      case "gives them one that a worker of theirs claimed"
        what_a_worker_of_theirs_claimed;
      case "tells anybody else who holds it, and changes nothing"
        another_holds_it;
      case
        "gives one job to one of many who ask at once, and tells the rest who"
        one_of_many;
      case "gives a job asked of somebody by name to them, and to nobody else"
        of_somebody_else;
      case "gives nobody a job that has ended, and says how it did"
        one_that_ended;
      case
        "takes nothing by a copy that comes after its sender gave the job back"
        late_copy;
      case "refuses a job the queue does not have" unknown;
      case
        "is refused at the gateway without the job, or the last attempt its \
         sender knows of"
        without_what_it_knows;
    ]
