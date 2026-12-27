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
  D.settle ~seconds:1.0 ();
  Check.equal
    ("the jobs for " ^ resource.Record_standin.id)
    (units (List.sort compare ids))
    (sorted (`List (ids_for w resource)))

(* A worker takes the job the rule asked for, and it is that one. *)
let taken ?number w resource =
  let worker = D.worker w "reader" in
  ignore (asked ?number w resource : Yojson.Safe.t);
  let job = D.claimed worker [ texts ] in
  Check.equal "the job claimed"
    (str (D.rules_job ?number resource))
    (str (D.id_of job));
  (worker, D.ref_of job)

let other_bytes = Record_standin.sha256 "other bytes"

(* What a job for a text reports: what became of it, and the content it is
   about. *)
let came_to word checksum =
  `Assoc [ ("anchoredText", str word); ("contentChecksum", str checksum) ]

let added (pdf : Record_standin.resource) =
  came_to "added" pdf.display.checksum

let transient = [ ("failureClass", str "transient") ]

(* A person asks for [resource] to be annotated: who, and the job's id. *)
let to_be_marked w (resource : Record_standin.resource) =
  let asker = D.person w "asker" in
  (asker, mark ~resource_id:resource.id asker [ motivation "highlighting" ])

(* The rule's jobs, which a worker takes one after the other: [id]'s fails for a
   passing reason each time it is tried, until it has failed for good. *)
let fails_for_good w id =
  let worker = D.worker w "reader" in
  let rec attempt left =
    let job = D.claimed worker [ texts ] in
    Check.equal "the job claimed" (str id) (str (D.id_of job));
    D.fail worker (D.ref_of job) "the engine is gone" ~extra:transient;
    if left > 0 then (
      ignore
        (D.until_status worker id "the job to be put back" "pending"
          : Yojson.Safe.t);
      attempt (left - 1))
  in
  attempt
    (Yojson.Safe.Util.to_int (max_retries ~yields:"anchored-text" "yield"));
  ignore
    (D.until_status worker id "the job to have failed" "failed" : Yojson.Safe.t)
