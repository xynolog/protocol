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
  Check.matching "the wake-up"
    [ ("resourceId", str resource_id); ("userId", str owner.did) ]
    (D.woken w id).payload;
  let held = D.claimed (D.worker w "reader") [ texts ] in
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
         ( "contentChecksum",
           Check.at (D.text_of_a_pdf ()) [ "contentChecksum" ] );
         ("resourceId", str resource_id);
       ])
    (Check.at held [ "params" ]);
  Check.matching "the assignment"
    [
      ("requester", str owner.did);
      ("rule", str (Rule_jobs.name ()));
      ("yields", str "anchored-text");
    ]
    (D.assigned w id).payload

(* Ask again for what [id] is, and fail unless the queue still has it as [job],
   and woke nobody more. *)
let the_same w resource_id id job =
  let woken = List.length (D.wake_ups w id) in
  Check.equal "the job it answers with" (str id)
    (str (asked_by_a_rule w ~resource_id ~requester:"did:web:elsewhere.example"));
  D.settle ();
  let reader = D.person w "reader" in
  Check.equal "the job, which was asked for again" job (D.status_of reader id);
  Check.equal "the times workers were woken for it" (`Int woken)
    (`Int (List.length (D.wake_ups w id)));
  Check.equal "how many jobs the resource has" (`Int 1)
    (Check.at (D.listed ~resource_id reader ~limit:10) [ "total" ])

let said_twice w =
  let resource_id = D.resource_id () in
  let id = asked_by_a_rule w ~resource_id in
  ignore (D.woken w id : Bus_stream.frame);
  let reader = D.person w "reader" and worker = D.worker w "reader" in
  the_same w resource_id id (D.status_of reader id);
  let held = D.claimed worker [ texts ] in
  the_same w resource_id id held;
  D.complete worker (D.ref_of held)
    ~result:(`Assoc [ ("anchoredText", str "added") ]);
  the_same w resource_id id
    (D.until_status reader id "the job to have completed" "complete");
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
    (str (D.id_of (D.claimed worker [ texts ])));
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
        (`Int 403)
        (`Int (D.offered c "job:ask" payload).status))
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
      (`Assoc
         [
           ("jobType", str "mark");
           ("resourceId", str (D.resource_id ()));
           ( "params",
             `Assoc
               [
                 motivation "linking"; ("entityTypes", `List [ str "Unicorn" ]);
               ] );
         ])
  in
  Check.equal "the reply" (str "job:ask-failed") (str answer.channel);
  member_is "its message"
    (Some
       (str
          (D.refusal_text "entity-type-not-registered"
             ~fill:[ ("types", "Unicorn") ])))
    (D.message_of answer);
  nothing_queued w

let states_a_rule w =
  match for_a_text (D.resource_id ()) with
  | `Assoc job ->
      refused_at_door (D.sidecar w "asker") "job:create"
        (`Assoc (("rule", str (Rule_jobs.name ())) :: job));
      nothing_queued w
  | _ -> failwith "a job description is an object"

let cancelled w =
  let owner = D.person w "owner" and other = D.person w "other" in
  let id = asked_by_a_rule w ~requester:owner.did in
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request other (named id)));
  concluded w id
    [
      ("outcome", str "cancelled");
      ("requester", str owner.did);
      ("rule", str (Rule_jobs.name ()));
      ("cancelledBy", str other.did);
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
      case "has the cancellation of its job concluded with the rule" cancelled;
    ]
