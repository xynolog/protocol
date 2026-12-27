(* When a rule pauses (STEWARD.md § When a rule pauses): after as many failures
   in a row for a passing reason as the table says, the Steward asks for one
   thing at each look at everything, until one of the rule's jobs ends in any
   other way; and for what somebody's job wants all the same. What a rule's
   pause is told from is in the queue, so each case has a world of its own. *)

open Xynolog_conformance
open Support
open Case

let failures_in_a_row () = (Protocol.tables ()).steward_rules.pause_after_count

(* A PDF whose text a worker is asked for, and whose job fails for a passing
   reason, for good. *)
let broken w =
  let pdf = D.recorded w (D.person w "owner") in
  ignore (asked w pdf : Yojson.Safe.t);
  fails_for_good w (D.rules_job pdf);
  pdf

let broken_times w times =
  for _ = 1 to times do
    ignore (broken w : Record_standin.resource)
  done

let paused w =
  broken_times w (failures_in_a_row ());
  D.logged w [ "A rule pauses"; Rule_jobs.name () ]

(* Two PDFs nobody is told of: the older, and the newer. *)
let two_more w =
  let owner = D.person w "owner" in
  let older =
    D.recorded w owner ~told:false ~created:(Record_standin.ago 3600)
  in
  (older, D.recorded w owner ~told:false)

let asks_for_nothing w =
  paused w;
  only w (D.recorded w (D.person w "owner")) []

let but_for_a_mark_job w =
  paused w;
  let pdf = D.recorded w (D.person w "owner") in
  only w pdf [];
  let _, job_id = to_be_marked w pdf in
  ignore (asked w pdf : Yojson.Safe.t);
  only w pdf [ job_id; D.rules_job pdf ]

(* What a mark job wants is asked for as though the rule did not pause: a text
   whose job failed just now is not due for a day. *)
let but_not_before_it_is_due w =
  broken_times w (failures_in_a_row () - 1);
  let pdf = broken w in
  D.logged w [ "A rule pauses"; Rule_jobs.name () ];
  let _, job_id = to_be_marked w pdf in
  only w pdf [ job_id; D.rules_job pdf ]

(* The look at its start is one. *)
let one_at_a_look w =
  paused w;
  let older, newer = two_more w in
  D.restart_dispatcher w;
  ignore (asked w newer : Yojson.Safe.t);
  only w older []

let none_beside_an_open_one w =
  paused w;
  let older, newer = two_more w in
  ignore (asked w newer : Yojson.Safe.t);
  D.settle ~seconds:(2.5 *. D.timing w "retentionSweepMs") ();
  only w older [];
  (* It fails as those before it did, so the next look asks for one more. *)
  fails_for_good w (D.rules_job newer);
  ignore (asked w older : Yojson.Safe.t)

(* As soon as one of its jobs ends as it should, with no look to wait for. *)
let goes_on w =
  paused w;
  let older, newer = two_more w in
  D.restart_dispatcher w;
  let worker, ref = taken w newer in
  only w older [];
  D.text_added w newer;
  D.complete worker ref ~result:(added newer);
  ignore (asked w older : Yojson.Safe.t);
  D.logged w [ "A rule goes on"; Rule_jobs.name () ]

(* Nothing of the rule's ends: its failures are gone from the queue. *)
let goes_on_once_they_are_let_go_of w =
  paused w;
  D.logged ~timeout:40.0 w [ "A rule goes on"; Rule_jobs.name () ]

let begins_the_count_again w =
  broken_times w (failures_in_a_row () - 1);
  let read = D.recorded w (D.person w "owner") in
  let worker, ref = taken w read in
  D.text_added w read;
  D.complete worker ref ~result:(added read);
  ignore (broken w : Record_standin.resource);
  ignore (asked w (D.recorded w (D.person w "owner")) : Yojson.Safe.t)

let a_cancelled_one_says_nothing w =
  broken_times w (failures_in_a_row () - 1);
  let owner = D.person w "owner" in
  let pdf = D.recorded w owner in
  ignore (asked w pdf : Yojson.Safe.t);
  Check.that "the cancellation is answered true"
    (D.cancelled (D.cancel_request owner (named (D.rules_job pdf))));
  ignore (broken w : Record_standin.resource);
  only w (D.recorded w owner) []

let tests implementations =
  let alone ?timing title c =
    with_steward implementations ?timing title [ c ]
  in
  alone "a rule that pauses"
    (case "asks for nothing it is told of" asks_for_nothing)
  @ alone "a rule that pauses, and a mark job"
      (case "asks at once for the text of what somebody's mark job is on"
         but_for_a_mark_job)
  @ alone "a rule that pauses, and a mark job on what just failed"
      (case
         "does not ask again before its day for what somebody's mark job is on"
         but_not_before_it_is_due)
  @ alone "a rule that pauses, at a look"
      (case
         "asks for one text at a look at everything, the newest resource's, \
          and is paused still after a restart"
         one_at_a_look)
  @ alone
      ~timing:[ ("retentionSweepMs", 1_000) ]
      "a rule that pauses, at each look"
      (case
         "asks for none at a look while its last is open, and for the next at \
          one after that has failed too"
         none_beside_an_open_one)
  @ alone "the end of a rule's pause"
      (case "goes on with everything as soon as one of its jobs ends well"
         goes_on)
  @ alone
      ~timing:[ ("retentionMs", 15_000); ("retentionSweepMs", 1_000) ]
      "the end of a rule's pause, with no job"
      (case "goes on once the queue has let go of the jobs that failed"
         goes_on_once_they_are_let_go_of)
  @ alone "a rule's count of failures"
      (case "begins again when one of its jobs ends well" begins_the_count_again)
  @ alone "a rule's count, and a cancelled job"
      (case "passes over a job that was cancelled" a_cancelled_one_says_nothing)
