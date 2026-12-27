open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Steward_pause_cases

(* The two rules: the one of definitions/tables/steward/rules.ml, and the one
   of definitions/tables/steward/rule_cases.ml. *)
let texts = "resource-text"
let archived = "archived-text"

(* A job of [rule]'s, or of somebody's, that ended at [hour] of one day. *)
let ended ?rule ?failure_class status hour =
  {
    rule;
    status;
    stop_asked = None;
    completed_at = Some (Printf.sprintf "2026-06-03T%02d:00:00.000Z" hour);
    failure_class;
  }

(* It failed for a passing reason. *)
let broken ?rule hour = ended ?rule ~failure_class:Transient Failed hour

(* One that has not ended. *)
let is ?rule ?stop_asked status =
  { rule; status; stop_asked; completed_at = None; failure_class = None }

let each rule hours = List.map (broken ~rule) hours

(* What the one asks for, and what the other does. *)
let ask of_texts of_archived =
  [
    { rule = texts; asks_for = of_texts };
    { rule = archived; asks_for = of_archived };
  ]

let v =
  Author.table "steward" "pause-cases" ~stamp
    {
      comment =
        "How much each rule asks for at a look at everything, by the jobs the \
         queue has, as every Steward must answer it (STEWARD.md § When a rule \
         pauses). A rule pauses while the last `pauseAfterCount` of its jobs \
         to end (definitions/tables/steward/rules.ml) all failed for a passing \
         reason. A Steward runs every case with two rules, `resource-text` and \
         the one of definitions/tables/steward/rule_cases.ml, and fails on a \
         difference. Neither rule's jobs say anything of the other.";
      cases =
        [
          {
            why = "a queue with no job";
            queue = [];
            rules = ask Everything Everything;
          };
          {
            why = "one failure fewer than has a rule pause";
            queue = each texts [ 1; 2 ];
            rules = ask Everything Everything;
          };
          {
            why = "as many as that: the rule pauses, and the other goes on";
            queue = each texts [ 1; 2; 3 ];
            rules = ask One Everything;
          };
          {
            why = "the same of the other rule";
            queue = each archived [ 1; 2; 3 ];
            rules = ask Everything One;
          };
          {
            why = "as many in a row, but of the two rules together";
            queue = each texts [ 1; 3 ] @ each archived [ 2; 4 ];
            rules = ask Everything Everything;
          };
          {
            why = "between a rule's failures the other's jobs ended well";
            queue =
              each texts [ 1; 3; 5 ]
              @ [
                  ended ~rule:archived Complete 2;
                  ended ~rule:archived Complete 4;
                  ended ~rule:archived Complete 6;
                ];
            rules = ask One Everything;
          };
          {
            why = "both rules' jobs fail";
            queue = each texts [ 1; 3; 5 ] @ each archived [ 2; 4; 6 ];
            rules = ask One One;
          };
          {
            why = "both pause, and the first has a job that waits";
            queue =
              each texts [ 1; 3; 5 ]
              @ each archived [ 2; 4; 6 ]
              @ [ is ~rule:texts Pending ];
            rules = ask Nothing One;
          };
          {
            why = "both pause, and a worker has a job of the second's";
            queue =
              each texts [ 1; 3; 5 ]
              @ each archived [ 2; 4; 6 ]
              @ [ is ~rule:archived Running ];
            rules = ask One Nothing;
          };
          {
            why =
              "a rule pauses, and the worker that has its one job was asked to \
               stop: nothing waits for that one";
            queue =
              each texts [ 1; 2; 3 ] @ [ is ~rule:texts Running ~stop_asked:() ];
            rules = ask One Everything;
          };
          {
            why = "a job that was put back has not ended";
            queue = each texts [ 1; 2 ] @ [ is ~rule:texts Pending ];
            rules = ask Everything Everything;
          };
          {
            why = "a job of its ended well after them: it goes on";
            queue = each texts [ 1; 2; 3 ] @ [ ended ~rule:texts Complete 4 ];
            rules = ask Everything Everything;
          };
          {
            why =
              "one ended well before them: it is when they ended that says \
               which are the last";
            queue = each texts [ 3; 2; 4 ] @ [ ended ~rule:texts Complete 1 ];
            rules = ask One Everything;
          };
          {
            why = "one of the last failed for what the worker found";
            queue =
              each texts [ 1; 2; 4 ]
              @ [ ended ~rule:texts ~failure_class:Deterministic Failed 3 ];
            rules = ask Everything Everything;
          };
          {
            why = "one of the last failed as withheld";
            queue =
              each texts [ 1; 2; 3 ]
              @ [ ended ~rule:texts ~failure_class:Withheld Failed 4 ];
            rules = ask Everything Everything;
          };
          {
            why = "a failure of no class is a passing one";
            queue = each texts [ 1; 3 ] @ [ ended ~rule:texts Failed 2 ];
            rules = ask One Everything;
          };
          {
            why =
              "a job that was cancelled is passed over, between them and after \
               them";
            queue =
              each texts [ 1; 3; 4 ]
              @ [ ended ~rule:texts Cancelled 2; ended ~rule:texts Cancelled 5 ];
            rules = ask One Everything;
          };
          {
            why = "and is no failure itself";
            queue = each texts [ 1; 2 ] @ [ ended ~rule:texts Cancelled 3 ];
            rules = ask Everything Everything;
          };
          {
            why = "jobs that somebody asked for fail: they are of no rule";
            queue = List.map (fun hour -> broken hour) [ 1; 2; 3 ];
            rules = ask Everything Everything;
          };
          {
            why =
              "somebody's job ended well after a rule's failed, and another of \
               theirs is open: the rule pauses still, and asks for one";
            queue = each texts [ 1; 2; 3 ] @ [ ended Complete 4; is Running ];
            rules = ask One Everything;
          };
        ];
    }
