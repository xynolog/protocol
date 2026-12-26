(* Claiming (JOBS.md § job:claim): a worker that its account has registered asks
   for the next job it takes, and holds the one it is given; one that holds a job
   is given that one again; that there is none is a decline; and of claims that
   come at once each job is given to one. *)

open Xynolog_conformance
open Support
open Case

let whole_record w =
  let creator = D.person w "creator" in
  let c = D.worker w "claimant" in
  let resource_id = D.resource_id () in
  let params =
    [
      motivation "linking";
      ("entityTypes", `List [ str "Place" ]);
      ("includeDescriptiveReferences", `Bool true);
    ]
  in
  let asked = D.asked_for ~resource_id creator "mark" (`Assoc params) in
  let worker = Fresh.uuid () in
  ignore
    (D.registered c [ D.entry ~id:worker [ D.marks "linking" ] ]
      : Yojson.Safe.t list);
  let answer = D.claim_by c worker in
  if not answer.ok then D.refused_with "job:claim" answer;
  let held = D.given c answer in
  is_job "the job claimed" "running" held.job;
  Check.matching "it"
    [
      ("params", `Assoc (("resourceId", str resource_id) :: params));
      ( "metadata",
        Edit.set_at [ "revision" ] (`Int 2) (Check.at asked [ "metadata" ]) );
      ("attempt", `Int 1);
      ("holder", str c.did);
      ("worker", str worker);
      ("progress", `Assoc []);
    ]
    held.job;
  List.iter
    (fun member -> is_time ("the job's " ^ member) held.job [ member ])
    [ "startedAt"; "heardAt" ];
  member_is "a context, of a job that has none" None held.context;
  last_event w held.job "job:assigned"
    [
      ("jobId", str held.id);
      ("jobType", str "mark");
      ("attempt", `Int 1);
      ("holder", str c.did);
      ("requester", str creator.did);
    ];
  Check.equal "the job, as its status is answered" held.job
    (D.status_of creator held.id)

let with_its_context w =
  let creator = D.person w "creator" in
  let params = D.generation (D.resource_id ()) in
  ignore (D.created creator "yield" params : string);
  let held = D.claimed (D.worker w "generator") [ D.yields ] in
  member_is "what it is to make the resource from"
    (Some (Check.at params [ "context" ]))
    held.context;
  lacks "the job" held.job [ "params"; "context" ]

let declines w =
  let answer = D.claim (D.worker w "early") (D.every_job ()) in
  declined answer

(* A worker of [c]'s that takes any job there is, on the account's list. *)
let any_job c =
  let id = Fresh.uuid () in
  ignore (D.registered c [ D.entry ~id (D.every_job ()) ] : Yojson.Safe.t list);
  id

let unregistered w =
  let creator = D.person w "creator" in
  let job_id = mark creator [ motivation "commenting" ] in
  let c = D.worker w "claims-late" and other = D.worker w "claims-in-time" in
  let refused_for what c worker =
    refused "job:claim" "not-registered" (D.claim_by c worker);
    Check.equal
      ("the job, which is not given to " ^ what)
      (str "pending")
      (str (D.status_now creator job_id))
  in
  refused_for "a worker nobody registered" c (Fresh.uuid ());
  let former = any_job c in
  let present = any_job c in
  refused_for "one that its account runs no more" c former;
  refused_for "one that another account runs" other present;
  ignore (D.registered c [ D.entry (D.every_job ()) ] : Yojson.Safe.t list);
  refused_for "one whose program has stopped" c present

(* Asked again while it holds a job: the one it holds, though another waits. *)
let the_one_it_holds w =
  let creator = D.person w "creator" in
  let c = D.worker w "claims-again" in
  let first = mark creator [ motivation "commenting" ] in
  let second = mark creator [ motivation "commenting" ] in
  let worker = any_job c in
  let claimed () =
    let answer = D.claim_by c worker in
    if not answer.ok then D.refused_with "job:claim" answer;
    D.given c answer
  in
  let held = claimed () in
  Check.equal "the job claimed" (str first) (str held.id);
  Check.equal "the job, claimed again" held.job (claimed ()).job;
  let stopping = D.stopped creator first in
  Check.equal "the job, claimed again once a stop is asked for" stopping
    (claimed ()).job;
  log_is w held.job [ "job:assigned"; "job:cancel-accepted" ];
  ignore (D.release held : Yojson.Safe.t);
  Check.equal "the job claimed once it has let go of that" (str second)
    (str (claimed ()).id)

let one_motivation w =
  let creator = D.person w "creator" in
  let worker = D.worker w "tagger" in
  let highlighting = mark creator [ motivation "highlighting" ] in
  let yielding = D.created creator "yield" (D.generation (D.resource_id ())) in
  declined (D.claim worker [ D.marks "tagging" ]);
  let waits what job_id =
    Check.equal what (str "pending") (str (D.status_now creator job_id))
  in
  waits "the highlighting job's status" highlighting;
  waits "the yield job's status" yielding;
  let tagging =
    mark creator
      [
        motivation "tagging";
        ("schemaId", str "irac");
        ("categories", `List [ str "Issue" ]);
      ]
  in
  Check.equal "the job claimed" (str tagging)
    (str (D.claimed worker [ D.marks "tagging" ]).id);
  waits "the highlighting job's status" highlighting

let yields_only w =
  let creator = D.person w "creator" in
  let worker = D.worker w "generator" in
  let commenting = mark creator [ motivation "commenting" ] in
  declined (D.claim worker [ D.yields ]);
  let yielding = D.created creator "yield" (D.generation (D.resource_id ())) in
  Check.equal "the job claimed" (str yielding)
    (str (D.claimed worker [ D.yields ]).id);
  Check.equal "the commenting job's status" (str "pending")
    (str (D.status_now creator commenting))

(* What a worker says it yields is what it is given, whichever of the two: each
   is declined while the other's is the one job there is. *)
let one_thing_yielded w =
  let creator = D.person w "creator" in
  let texts = D.texts "application/pdf" in
  let reader = D.worker w "reader" and generator = D.worker w "generator" in
  let generating =
    D.created creator "yield" (D.generation (D.resource_id ()))
  in
  declined (D.claim reader [ texts ]);
  Check.equal "the job a claim for resources is given" (str generating)
    (str (D.claimed generator [ D.yields ]).id);
  let reading =
    D.created ~resource_id:(D.resource_id ()) creator "yield"
      (D.text_of_a_pdf ())
  in
  declined (D.claim generator [ D.yields ]);
  Check.equal "the job a claim for texts is given" (str reading)
    (str (D.claimed reader [ texts ]).id)

let any_filter w =
  let creator = D.person w "creator" in
  let worker = D.worker w "picky" in
  let job_id = mark creator [ motivation "commenting" ] in
  declined (D.claim worker [ D.marks "tagging"; D.yields ]);
  Check.equal "the job's status" (str "pending")
    (str (D.status_now creator job_id));
  Check.equal "the job claimed" (str job_id)
    (str (D.claimed worker [ D.marks "tagging"; D.marks "commenting" ]).id)

let asked_of_somebody w =
  let creator = D.person w "creator" in
  let named = D.worker w "named" and other = D.worker w "other" in
  let job_id =
    D.created ~asked_of:named.did ~resource_id:(D.resource_id ()) creator "mark"
      (`Assoc [ motivation "assessing" ])
  in
  declined (D.claim other [ D.marks "assessing" ]);
  let held = D.claimed named [ D.marks "assessing" ] in
  Check.equal "the job claimed" (str job_id) (str held.id);
  last_event w held.job "job:assigned" [ ("askedOf", str named.did) ]

(* Each of [accounts] runs one worker that takes [accepts], and all of them claim
   at once: the answers. *)
let at_once accounts accepts =
  let workers =
    List.map
      (fun c ->
        let id = Fresh.uuid () in
        ignore (D.registered c [ D.entry ~id accepts ] : Yojson.Safe.t list);
        (c, id))
      accounts
  in
  Eio.Fiber.List.map (fun (c, id) -> (c, D.claim_by c id)) workers

let one_of_many w =
  let creator = D.person w "creator" in
  let accounts =
    List.init 5 (fun n -> D.worker w (Printf.sprintf "racer-%d" n))
  in
  for _ = 1 to 3 do
    let job_id = mark creator [ motivation "highlighting" ] in
    let won, lost =
      List.partition
        (fun (_, (answer : D.answer)) -> answer.ok)
        (at_once accounts [ D.marks "highlighting" ])
    in
    Check.equal "the jobs given out"
      (`List [ str job_id ])
      (`List (List.map (fun (c, answer) -> str (D.given c answer).id) won));
    List.iter (fun (_, answer) -> declined answer) lost
  done

let two_of_two w =
  let creator = D.person w "creator" in
  let first = mark creator [ motivation "assessing" ] in
  let second = mark creator [ motivation "assessing" ] in
  let claimed =
    List.map
      (fun (c, (answer : D.answer)) ->
        if not answer.ok then D.refused_with "job:claim" answer;
        (D.given c answer).id)
      (at_once
         [ D.worker w "left"; D.worker w "right" ]
         [ D.marks "assessing" ])
  in
  Check.equal "the jobs claimed"
    (units (List.sort compare [ first; second ]))
    (units (List.sort compare claimed))

let names_no_worker w =
  let c = D.worker w "vague" in
  List.iter
    (refused_at_door c "job:claim")
    [
      `Assoc [];
      `Assoc [ ("worker", str "") ];
      `Assoc
        [
          ("worker", str (Fresh.uuid ()));
          ("accepts", `List [ D.marks "highlighting" ]);
        ];
    ]

let tests implementations =
  with_dispatcher implementations "job:claim"
    [
      case
        "gives a worker the whole job, which its account holds from then on, \
         and the log says so"
        whole_record;
      case "gives what a resource is to be made from beside the job"
        with_its_context;
      case "declines when nothing waits" declines;
      case
        "refuses a worker that its account has not registered, or no longer, \
         or without an id, and gives it nothing"
        unregistered;
      case
        "gives a worker that holds a job that one again, and no other until it \
         has let go of it"
        the_one_it_holds;
      case
        "gives a worker of one motivation no job of another, and no yield job"
        one_motivation;
      case "gives a worker that yields no mark job" yields_only;
      case
        "gives a worker that makes texts no job that yields a resource, and \
         one that makes those no job that yields a text"
        one_thing_yielded;
      case "gives a job that matches any one of what a worker takes" any_filter;
      case
        "gives a job asked of somebody by name to a worker of theirs, and to \
         no other"
        asked_of_somebody;
      case "gives one waiting job to exactly one of many claims at once"
        one_of_many;
      case "gives two waiting jobs to two claims at once, one each" two_of_two;
      case
        "is refused at the gateway where it names no worker, or says what it \
         takes: that is in the registration"
        names_no_worker;
    ]
