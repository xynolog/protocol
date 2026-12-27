(* What the Steward's files share: a file's cases run against the program that
   holds one, in a world of their own. A case says what the record has, and
   reads what the queue then has for it. *)

open Xynolog_conformance
include Dispatcher_case

let with_steward = with_dispatcher ~suite:"steward"
let texts = D.texts "application/pdf"
let day = 24 * 60 * 60

(* Wait for the [number]th job the rule asks for, for a text of [resource]: the
   job, as it is announced first. *)
let asked ?number ?timeout w resource =
  D.announced ?timeout w
    (D.rules_job ?number resource)
    "as asked for" (Fun.const true)

(* The jobs the queue has for [resource], by their ids. *)
let ids_for w resource =
  List.map
    (fun job -> str (D.id_of job))
    (D.jobs_of (D.person w "reader") resource)

(* Fail unless the queue comes to have the jobs [ids] for [resource], and no
   other once there has been time for it. *)
let only w resource ids =
  D.pause ~seconds:1.0 ();
  Check.equal
    ("the jobs for " ^ resource.Record_standin.id)
    (units (List.sort compare ids))
    (sorted (`List (ids_for w resource)))

(* A worker claims the job [id], and is given that one. *)
let claimed w id =
  let held = D.claimed (D.worker w "reader") [ texts ] in
  Check.equal "the job claimed" (str id) (str held.id);
  held

(* A worker is given the job the rule asked for. *)
let taken ?number w resource =
  ignore (asked ?number w resource : Yojson.Safe.t);
  claimed w (D.rules_job ?number resource)

let other_bytes = Record_standin.sha256 "other bytes"

(* What a job for a text reports: what became of it, and the content it is
   about. *)
let came_to word checksum =
  `Assoc [ ("anchoredText", str word); ("contentChecksum", str checksum) ]

let added (pdf : Record_standin.resource) = came_to "added" pdf.display.checksum

(* Whoever has a job for a text ends it with that. *)
let reports held result = ignore (D.complete held ~result : Yojson.Safe.t)
let transient = [ ("failureClass", str "transient") ]

(* A person asks for [resource] to be annotated: who, and the job's id. *)
let to_be_marked w (resource : Record_standin.resource) =
  let asker = D.person w "asker" in
  (asker, mark ~resource_id:resource.id asker [ motivation "highlighting" ])

(* The rule's jobs, which a worker takes one after the other: [id]'s fails for a
   passing reason each time it is tried, until it has failed for good. *)
let fails_for_good w id =
  let budget =
    Yojson.Safe.Util.to_int (max_retries ~yields:"anchored-text" "yield")
  in
  for tried = 0 to budget do
    is_job "the job, once it has failed"
      (if tried < budget then "pending" else "failed")
      (D.fail (claimed w id) "the engine is gone" ~extra:transient)
  done
