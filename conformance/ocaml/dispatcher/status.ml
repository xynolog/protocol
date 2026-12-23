(* Reading a job (JOBS.md § job:status-requested): the job as the queue holds
   it, in every state, a yield job's params without their context, and a
   refusal for a job the dispatcher does not know. *)

open Xynolog_conformance
open Support
open Case

(* [status] is a Job in the state [word]: the schema, whose variants are
   closed, says which fields that state has. *)
let is_job what word status =
  Check.equal
    (what ^ "'s refusals as a Job")
    (`List [])
    (`List (List.map str (Protocol.against "Job" status)));
  Check.equal (what ^ "'s state") (str word) (Check.at status [ "status" ])

let unknown w =
  let answer = D.status (D.person w "reader") (Fresh.job_id ()) in
  Check.equal "the reply's channel" (str "job:status-failed")
    (str answer.channel);
  member_is "the reply's message"
    (Some (str (D.refusal_text "job-not-found")))
    (D.message_of answer);
  member_is "the reply's code"
    (Option.map
       (fun code -> str (D.code_word code))
       (D.refusal "job-not-found").code)
    (D.code_of answer)

let every_state w =
  let creator = D.person w "creator" in
  let pending_id = mark creator [ motivation "commenting" ] in
  let pending = D.status_of creator pending_id in
  is_job "the pending status" "pending" pending;
  Check.matching "the pending status's metadata"
    [
      ("id", str pending_id);
      ("type", str "mark");
      ("userId", str creator.did);
      ("retryCount", `Int 0);
      ("maxRetries", max_retries "mark");
    ]
    (Check.at pending [ "metadata" ]);
  is_time "the pending status's created" pending [ "metadata"; "created" ];
  Check.equal "the pending status's motivation" (str "commenting")
    (Check.at pending [ "params"; "motivation" ]);
  let worker = D.worker w "reporter" in
  let job = D.claimed worker [ D.marks "commenting" ] in
  is_job "the running status" "running" (D.status_of creator pending_id);
  let complete = D.running w in
  D.complete
    ~result:(`Assoc [ ("found", `Int 1); ("persisted", `Int 1) ])
    complete.worker complete.ref;
  is_job "the complete status" "complete"
    (D.until_status creator complete.ref.job_id "completion" "complete");
  D.fail
    ~extra:[ ("failureClass", str "deterministic") ]
    worker (D.ref_of job) "broken";
  let failed = D.until_status creator pending_id "failure" "failed" in
  is_job "the failed status" "failed" failed;
  Check.equal "the failed status's class" (str "deterministic")
    (Check.at failed [ "failureClass" ]);
  Check.equal "the failed status's startedAt, its claim's"
    (Check.at job [ "startedAt" ])
    (Check.at failed [ "startedAt" ]);
  let cancelled_id = mark creator [ motivation "commenting" ] in
  ignore
    (D.cancel_request creator (`Assoc [ ("jobId", str cancelled_id) ])
      : D.answer);
  is_job "the cancelled status" "cancelled" (D.status_of creator cancelled_id)

let yield_without_context w =
  let creator = D.person w "creator" in
  let resource_id = D.resource_id () in
  let pending_id = D.created creator "yield" (D.generation resource_id) in
  let pending = D.status_of creator pending_id in
  is_job "the pending yield job's status" "pending" pending;
  Check.matching "the pending yield job's params"
    [ ("resourceId", str resource_id); ("title", str "A generated resource") ]
    (Check.at pending [ "params" ]);
  lacks "the pending yield job's params" pending [ "params"; "context" ];
  let held = D.claimed (D.worker w "generator") [ D.yields ] in
  Check.that "the claim of a yield job carries its context"
    (Protocol.at held [ "params"; "context" ] <> None);
  let running = D.status_of creator (D.id_of held) in
  is_job "the running yield job's status" "running" running;
  lacks "the running yield job's params" running [ "params"; "context" ]

let tests implementations =
  with_dispatcher implementations "job:status-requested"
    [
      case "answers a job it does not know with Job not found" unknown;
      case
        "answers the job as the queue holds it, in every state, with who asked \
         for it and when"
        every_state;
      case "answers a yield job's params without their context"
        yield_without_context;
    ]
