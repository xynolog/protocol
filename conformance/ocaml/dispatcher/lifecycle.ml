(* A job's life, end to end (JOBS.md § The job record, § The state machine):
   asked for, claimed, done and read back, each step recorded in the log of its
   resource before it is so. *)

open Xynolog_conformance
open Support
open Case

let end_to_end w =
  let creator = D.person w "alice" in
  let worker = D.worker w "highlighter" in
  let resource_id = D.resource_id () in
  let params = [ motivation "highlighting"; ("density", `Int 3) ] in
  let asked = D.asked_for ~resource_id creator "mark" (`Assoc params) in
  let job_id = D.id_of asked in
  Check.equal "the job id's refusals as a JobId" (`List [])
    (`List (List.map str (Protocol.against "JobId" (str job_id))));
  is_job "the job asked for" "pending" asked;
  Check.matching "its metadata"
    [
      ("type", str "mark");
      ("userId", str creator.did);
      ("revision", `Int 1);
      ("retryCount", `Int 0);
      ("maxRetries", max_retries "mark");
    ]
    (Check.at asked [ "metadata" ]);
  Check.equal "its params"
    (`Assoc (("resourceId", str resource_id) :: params))
    (Check.at asked [ "params" ]);
  log_is w asked [];
  Check.equal "the job, as it is announced" asked
    (D.announced w job_id "as it was asked for" (revision_is 1));
  let held = D.claimed worker [ D.marks "highlighting" ] in
  is_job "the job claimed" "running" held.job;
  Check.matching "it"
    [
      ( "metadata",
        Edit.set_at [ "revision" ] (`Int 2) (Check.at asked [ "metadata" ]) );
      ("params", Check.at asked [ "params" ]);
      ("attempt", `Int 1);
      ("holder", str worker.did);
      ("progress", `Assoc []);
    ]
    held.job;
  last_event w asked "job:assigned"
    [
      ("jobId", str job_id);
      ("jobType", str "mark");
      ("attempt", `Int 1);
      ("holder", str worker.did);
      ("requester", str creator.did);
    ];
  D.makes w job_id (annotations 3);
  let ended = D.complete ~result:counts held in
  is_job "the job done" "complete" ended;
  Check.matching "it"
    [
      ( "metadata",
        Edit.set_at [ "revision" ] (`Int 3) (Check.at asked [ "metadata" ]) );
      ("params", Check.at asked [ "params" ]);
      ("attempt", `Int 1);
      ("holder", str worker.did);
      ("startedAt", Check.at held.job [ "startedAt" ]);
      ("made", annotations 3);
      ("result", counts);
    ]
    ended;
  log_is w asked [ "job:assigned"; "job:completed" ];
  Check.equal "the job, as its status is answered" ended
    (D.status_of creator job_id);
  Check.equal "the job, as its end is announced" ended
    (D.announced w job_id "complete" (revision_is 3))

let tests implementations =
  with_dispatcher implementations "a job from its asking to its end"
    [
      case
        "is asked for, claimed, done and read back, each write counted, and \
         its holder and its end are in the log of its resource"
        end_to_end;
    ]
