(* What a rule asks for (JOBS.md § job:ask): a job under the id its sender
   states, for whom that says and by which rule, once however often it is said;
   admitted by the checks of a job:create, and only from a service. *)

open Xynolog_conformance
open Support
open Case

let texts = D.texts "application/pdf"

let as_it_says w =
  let owner = D.person w "owner" in
  let resource_id = D.resource_id () in
  let id = asked_by_a_rule w ~resource_id ~requester:owner.did in
  let job = D.status_of owner id in
  is_job "the job asked for" "pending" job;
  Check.matching "its metadata"
    [
      ("id", str id);
      ("type", str "yield");
      ("userId", str owner.did);
      ("rule", str (Rule_jobs.name ()));
      ("retryCount", `Int 0);
      ("maxRetries", max_retries ~yields:"anchored-text" "yield");
    ]
    (Check.at job [ "metadata" ]);
  is_time "its creation" job [ "metadata"; "created" ];
  Check.equal "the job, as it is announced" job
    (D.announced w id "as it was asked for" (revision_is 1));
  let held = (D.claimed (D.worker w "reader") [ texts ]).job in
  Check.matching "the job, as it is handed out"
    [
      ("id", str id);
      ("userId", str owner.did);
      ("rule", str (Rule_jobs.name ()));
    ]
    (Check.at held [ "metadata" ]);
  Check.equal "its params"
    (`Assoc
       [
         ("yields", str "anchored-text");
         ("mediaType", str "application/pdf");
         ("contentChecksum", Check.at (D.text_of_a_pdf ()) [ "contentChecksum" ]);
         ("resourceId", str resource_id);
       ])
    (Check.at held [ "params" ]);
  last_event w held "job:assigned"
    [
      ("requester", str owner.did);
      ("rule", str (Rule_jobs.name ()));
      ("yields", str "anchored-text");
    ]

(* Ask again for what [id] is, and fail unless the queue still has it as
   [job]. *)
let the_same w resource_id id job =
  Check.equal "the job it answers with" (str id)
    (str
       (asked_by_a_rule w ~resource_id ~requester:"did:web:elsewhere.example"));
  let reader = D.person w "reader" in
  Check.equal "the job, which was asked for again" job (D.status_of reader id);
  Check.equal "how many jobs the resource has" (`Int 1)
    (Check.at (D.listed ~resource_id reader ~limit:10) [ "total" ])

let said_twice w =
  let resource_id = D.resource_id () in
  let id = asked_by_a_rule w ~resource_id in
  let reader = D.person w "reader" and worker = D.worker w "reader" in
  the_same w resource_id id (D.status_of reader id);
  let held = D.claimed worker [ texts ] in
  the_same w resource_id id held.job;
  the_same w resource_id id (D.complete held ~result:added);
  nothing_queued w

let said_at_once w =
  let resource_id = D.resource_id () in
  let ids =
    Eio.Fiber.List.map
      (fun () -> asked_by_a_rule w ~resource_id)
      (List.init 5 (Fun.const ()))
  in
  let worker = D.worker w "reader" in
  Check.equal "the job handed out"
    (str (List.hd ids))
    (str (D.claimed worker [ texts ]).id);
  nothing_queued w

let only_a_service w =
  let resource_id = D.resource_id () in
  let payload =
    `Assoc
      [
        ("jobId", str (rules_id resource_id));
        ("requester", str "did:web:record.example:users:somebody");
        ("rule", str (Rule_jobs.name ()));
        ("job", for_a_text resource_id);
      ]
  in
  List.iter
    (fun (who, c) ->
      Check.equal
        ("the gateway's answer to " ^ who)
        (`Int 403) (`Int (D.offered c "job:ask" payload).status))
    [ ("a person", D.person w "creator"); ("a worker", D.worker w "reader") ];
  nothing_queued w

(* One member of what a job:ask must say, left out. *)
let says_it_all w =
  let resource_id = D.resource_id () in
  let whole =
    [
      ("jobId", str (rules_id resource_id));
      ("requester", str "did:web:record.example:users:somebody");
      ("rule", str (Rule_jobs.name ()));
      ("job", for_a_text resource_id);
    ]
  in
  let asker = D.sidecar w "asker" in
  List.iter
    (fun (name, _) ->
      refused_at_door asker "job:ask" (`Assoc (List.remove_assoc name whole)))
    whole;
  refused_at_door asker "job:ask"
    (`Assoc (("rule", str "no-such-rule") :: List.remove_assoc "rule" whole));
  nothing_queued w

let same_checks w =
  let asker = D.sidecar w "asker" in
  let answer =
    D.ask asker ~job_id:(Fresh.job_id ())
      ~requester:"did:web:record.example:users:somebody"
      ~rule:(Rule_jobs.name ())
      (D.description ~resource_id:(D.resource_id ()) "mark"
         (`Assoc
            [ motivation "linking"; ("entityTypes", `List [ str "Unicorn" ]) ]))
  in
  refused "job:ask" "entity-type-not-registered"
    ~fill:[ ("types", "Unicorn") ]
    answer;
  nothing_queued w

let states_a_rule w =
  match for_a_text (D.resource_id ()) with
  | `Assoc job ->
      refused_at_door (D.sidecar w "asker") "job:create"
        (asking_for (`Assoc (("rule", str (Rule_jobs.name ())) :: job)));
      nothing_queued w
  | _ -> failwith "a job description is an object"

let cancelled w =
  let owner = D.person w "owner" and other = D.person w "other" in
  let id = asked_by_a_rule w ~requester:owner.did in
  last_event w (D.stopped other id) "job:cancelled"
    [
      ("requester", str owner.did);
      ("rule", str (Rule_jobs.name ()));
      ("cancelRequestedBy", str other.did);
    ]

let tests implementations =
  with_dispatcher implementations "job:ask"
    [
      case
        "makes the job under the id it states, for whom and by which rule it \
         says, and hands it out and has it recorded so"
        as_it_says;
      case
        "changes nothing where the queue has a job of that id, waiting, \
         running or over, and answers as for a new one"
        said_twice;
      case "makes one job of asks that come at once" said_at_once;
      case "is refused at the gateway from a person and from a worker"
        only_a_service;
      case
        "is refused at the gateway without its id, whom it is for, its rule or \
         its job, or by a rule there is not"
        says_it_all;
      case "is held to the checks of a job:create, and refused in its words"
        same_checks;
      case
        "is what says that a rule asked: a job:create that states one is \
         refused at the gateway"
        states_a_rule;
      case "has the cancellation of its job recorded with the rule" cancelled;
    ]
