open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Jobs_turn_cases

(* An instant of one day, by its hour. *)
let at hour = Printf.sprintf "2026-06-03T%02d:00:00.000Z" hour

(* [stated] where [so], and absent where not. *)
let when_ so = if so then Some () else None

let job ?(status = Pending) ?(rule = false) ?asked_of ?(by_hand = false) ?makes
    ?(replaces = false) ?(stop_asked = false) ?yields job_type resource_id hour
    id =
  {
    id;
    job_type;
    yields;
    resource_id;
    status;
    created = at hour;
    rule = when_ rule;
    asked_of;
    by_hand = when_ by_hand;
    makes;
    replaces = when_ replaces;
    stop_asked = when_ stop_asked;
  }

(* A job that annotates [resource_id], one that makes its text, and one that
   makes another resource from it. *)
let mark ?status ?asked_of resource_id = job ?status ?asked_of Mark resource_id

let text ?status ?rule ?asked_of ?by_hand ?replaces ?stop_asked resource_id =
  job ?status ?rule ?asked_of ?by_hand ?replaces ?stop_asked
    ~yields:Anchored_text Yield resource_id

let generation ?status ?asked_of ?by_hand ?makes resource_id =
  job ?status ?asked_of ?by_hand ?makes ~yields:Resource Yield resource_id

let v =
  Author.table "jobs" "turn-cases" ~stamp
    {
      comment =
        "Which of the pending jobs a claim may be given, and whose turn is \
         first, as every queue must answer it (JOBS.md § In what order, § What \
         a claim passes over). A claim is given the first of these that it \
         matches. The queue works it out from its own records alone, at each \
         claim, and writes nothing of it. A job asked of somebody else by name \
         has no turn. A `mark` job is passed over while the job for its \
         resource's text that was asked for last is `pending`, or `running` in \
         a worker's hands, and was not asked to stop. The job that makes the \
         resource is such a job, where the file it makes has no text of its \
         own. One that states a `replaces`, or was asked of somebody by name, \
         is none. What was asked of the claiming account by name comes first, \
         the oldest first; then what people asked for, the oldest first; then \
         what rules asked for, the newest first; and a job that another waits \
         for stands where the first that waits for it does, where that is \
         before its own place. For that a job asked of somebody else stands as \
         one asked of nobody. A dispatcher runs every case, and fails on a \
         difference.";
      cases =
        [
          { why = "a queue with no job"; queue = []; turns = [] };
          {
            why = "what people asked for, the oldest first";
            queue =
              [
                mark "res-1" 3 "job-c";
                generation "res-1" 1 "job-a";
                text "res-2" 2 "job-b";
              ];
            turns = [ "job-a"; "job-b"; "job-c" ];
          };
          {
            why = "two of one instant: by their ids";
            queue = [ mark "res-1" 1 "job-b"; mark "res-1" 1 "job-a" ];
            turns = [ "job-a"; "job-b" ];
          };
          {
            why =
              "what a rule asked for comes after them, however old, the newest \
               first, and of one instant by their ids";
            queue =
              [
                text "res-1" 1 "job-a" ~rule:true;
                text "res-2" 3 "job-c" ~rule:true;
                text "res-3" 3 "job-b" ~rule:true;
                mark "res-4" 4 "job-d";
              ];
            turns = [ "job-d"; "job-b"; "job-c"; "job-a" ];
          };
          {
            why = "a job that is no longer pending has no turn";
            queue =
              [
                mark "res-1" 1 "job-a" ~status:Running;
                mark "res-1" 2 "job-b" ~status:Complete;
                mark "res-1" 3 "job-c" ~status:Failed;
                mark "res-1" 4 "job-d" ~status:Cancelled;
                mark "res-1" 5 "job-e";
              ];
            turns = [ "job-e" ];
          };
          {
            why =
              "a mark job is passed over while the text of its resource waits \
               to be made, and the text stands in its place";
            queue =
              [
                generation "res-9" 1 "job-a";
                mark "res-1" 2 "job-b";
                generation "res-9" 3 "job-c";
                text "res-2" 6 "job-d" ~rule:true;
                text "res-1" 5 "job-e" ~rule:true;
              ];
            turns = [ "job-a"; "job-e"; "job-c"; "job-d" ];
          };
          {
            why = "and while a worker makes it";
            queue =
              [
                mark "res-1" 2 "job-b";
                text "res-1" 5 "job-e" ~rule:true ~status:Running;
              ];
            turns = [];
          };
          {
            why = "it is given out once that has ended, however it ended";
            queue =
              [
                mark "res-1" 1 "job-a";
                text "res-1" 5 "job-e" ~rule:true ~status:Complete;
                mark "res-2" 2 "job-b";
                text "res-2" 6 "job-f" ~status:Failed;
                mark "res-3" 3 "job-c";
                text "res-3" 7 "job-g" ~status:Cancelled;
              ];
            turns = [ "job-a"; "job-b"; "job-c" ];
          };
          {
            why = "and once a worker was asked to stop it";
            queue =
              [
                mark "res-1" 1 "job-a";
                text "res-1" 5 "job-e" ~status:Running ~stop_asked:true;
              ];
            turns = [ "job-a" ];
          };
          {
            why =
              "a job that is to replace a text holds nothing back, since there \
               is one, and stands in its own place";
            queue =
              [
                mark "res-1" 1 "job-a";
                mark "res-2" 2 "job-b";
                text "res-1" 5 "job-e" ~replaces:true;
              ];
            turns = [ "job-a"; "job-b"; "job-e" ];
          };
          {
            why = "a text of another resource holds nothing back";
            queue =
              [ mark "res-1" 1 "job-a"; text "res-2" 5 "job-e" ~rule:true ];
            turns = [ "job-a"; "job-e" ];
          };
          {
            why =
              "a job that makes a resource waits for no text, and is waited \
               for by none";
            queue =
              [
                generation "res-1" 1 "job-a";
                mark "res-2" 2 "job-b";
                generation "res-2" 3 "job-c";
                text "res-1" 5 "job-e" ~rule:true;
              ];
            turns = [ "job-a"; "job-b"; "job-c"; "job-e" ];
          };
          {
            why =
              "several wait for one text: it stands where the first of them \
               does";
            queue =
              [
                generation "res-9" 1 "job-a";
                mark "res-1" 4 "job-d";
                mark "res-1" 2 "job-b";
                generation "res-9" 3 "job-c";
                text "res-1" 5 "job-e" ~rule:true;
              ];
            turns = [ "job-a"; "job-e"; "job-c" ];
          };
          {
            why =
              "of two texts of its resource it waits for the one asked for \
               last, which stands in its place, and the other in its own";
            queue =
              [
                text "res-1" 5 "job-e" ~rule:true;
                text "res-1" 6 "job-f" ~rule:true;
                mark "res-1" 2 "job-b";
                generation "res-9" 3 "job-c";
              ];
            turns = [ "job-f"; "job-c"; "job-e" ];
          };
          {
            why =
              "it is given out once that one has ended, though the one before \
               it waits still";
            queue =
              [
                text "res-1" 5 "job-e" ~rule:true;
                text "res-1" 6 "job-f" ~rule:true ~status:Complete;
                mark "res-1" 2 "job-b";
              ];
            turns = [ "job-b"; "job-e" ];
          };
          {
            why = "and though a worker has it";
            queue =
              [
                text "res-1" 5 "job-e" ~rule:true ~status:Running;
                text "res-1" 6 "job-f" ~status:Failed;
                mark "res-1" 2 "job-b";
              ];
            turns = [ "job-b" ];
          };
          {
            why = "and once that one was asked to stop, or was cancelled";
            queue =
              [
                text "res-1" 5 "job-e" ~status:Running;
                text "res-1" 6 "job-f" ~status:Running ~stop_asked:true;
                mark "res-1" 1 "job-a";
                text "res-2" 5 "job-g" ~status:Running;
                text "res-2" 6 "job-h" ~status:Cancelled;
                mark "res-2" 2 "job-b";
              ];
            turns = [ "job-a"; "job-b" ];
          };
          {
            why = "of two asked for at one instant, the last is so by its id";
            queue =
              [
                text "res-1" 5 "job-f" ~status:Complete;
                text "res-1" 5 "job-e" ~status:Running;
                mark "res-1" 1 "job-a";
                text "res-2" 5 "job-h" ~status:Running;
                text "res-2" 5 "job-g" ~status:Complete;
                mark "res-2" 2 "job-b";
              ];
            turns = [ "job-a" ];
          };
          {
            why =
              "a job that is to replace a text is not the last asked for one: \
               it is none of them";
            queue =
              [
                text "res-1" 5 "job-e" ~rule:true ~status:Running;
                text "res-1" 6 "job-f" ~replaces:true ~status:Complete;
                mark "res-1" 2 "job-b";
              ];
            turns = [];
          };
          {
            why =
              "the first of two has ended and the last has not: it goes on \
               waiting";
            queue =
              [
                text "res-1" 5 "job-e" ~rule:true ~status:Complete;
                text "res-1" 6 "job-f" ~rule:true ~status:Running;
                mark "res-1" 2 "job-b";
              ];
            turns = [];
          };
          {
            why =
              "a text somebody asked for after the mark job stands where that \
               does, and one they asked for before it keeps its place";
            queue =
              [
                text "res-2" 1 "job-a";
                mark "res-1" 2 "job-b";
                generation "res-9" 3 "job-c";
                mark "res-2" 4 "job-d";
                text "res-1" 5 "job-e";
              ];
            turns = [ "job-a"; "job-e"; "job-c" ];
          };
          {
            why =
              "what was asked of the claiming account by name comes before \
               what was asked of nobody, the oldest first, and what was asked \
               of somebody else has no turn";
            queue =
              [
                mark "res-1" 1 "job-a";
                mark "res-1" 2 "job-b" ~asked_of:Another;
                generation "res-1" 4 "job-d" ~asked_of:Claimant;
                mark "res-1" 3 "job-c" ~asked_of:Claimant;
              ];
            turns = [ "job-c"; "job-d"; "job-a" ];
          };
          {
            why =
              "a text that was asked of somebody by name holds nothing back, \
               whoever that is: they may take days";
            queue =
              [
                text "res-1" 5 "job-e" ~asked_of:Another;
                mark "res-1" 1 "job-a";
                text "res-2" 6 "job-f" ~asked_of:Claimant ~status:Running;
                mark "res-2" 2 "job-b";
              ];
            turns = [ "job-a"; "job-b" ];
          };
          {
            why =
              "and is not the last asked for: the one before it holds the job \
               back still";
            queue =
              [
                text "res-1" 5 "job-e" ~status:Running;
                text "res-1" 6 "job-f" ~asked_of:Another;
                mark "res-1" 1 "job-a";
              ];
            turns = [];
          };
          {
            why =
              "a text that somebody took by its id holds nothing back either, \
               though it is the last";
            queue =
              [
                text "res-1" 5 "job-e" ~status:Running;
                text "res-1" 6 "job-f" ~status:Running ~by_hand:true;
                mark "res-1" 1 "job-a";
              ];
            turns = [ "job-a" ];
          };
          {
            why =
              "a mark job on a resource whose maker is still at work waits, \
               where the file it makes has no text of its own";
            queue =
              [
                generation "res-9" 1 "job-e" ~makes:"res-1" ~status:Running;
                mark "res-1" 2 "job-a";
                generation "res-9" 1 "job-f" ~status:Running;
                mark "res-2" 3 "job-b";
              ];
            turns = [ "job-b" ];
          };
          {
            why = "and so while its maker's job was given back and waits";
            queue =
              [
                generation "res-9" 3 "job-e" ~makes:"res-1";
                mark "res-1" 2 "job-a";
                mark "res-2" 1 "job-b";
              ];
            turns = [ "job-b"; "job-e" ];
          };
          {
            why = "but not while a person makes it, who makes no text of it";
            queue =
              [
                generation "res-9" 1 "job-e" ~makes:"res-1" ~status:Running
                  ~by_hand:true;
                mark "res-1" 3 "job-a";
                generation "res-9" 2 "job-f" ~makes:"res-2" ~status:Running
                  ~asked_of:Another;
                mark "res-2" 4 "job-b";
              ];
            turns = [ "job-a"; "job-b" ];
          };
          {
            why =
              "a text asked for after its resource was made is the last, and \
               the maker holds nothing back then";
            queue =
              [
                generation "res-9" 1 "job-e" ~makes:"res-1" ~status:Running;
                text "res-1" 5 "job-f" ~rule:true ~status:Complete;
                mark "res-1" 6 "job-a";
              ];
            turns = [ "job-a" ];
          };
          {
            why =
              "a text that a job asked of the claiming account waits for \
               stands where that does";
            queue =
              [
                mark "res-9" 1 "job-a";
                mark "res-1" 3 "job-c" ~asked_of:Claimant;
                text "res-1" 5 "job-e" ~rule:true;
              ];
            turns = [ "job-e"; "job-a" ];
          };
          {
            why =
              "and one that a job asked of somebody else waits for stands \
               where that would if it were asked of nobody";
            queue =
              [
                mark "res-9" 1 "job-a";
                mark "res-1" 2 "job-b" ~asked_of:Another;
                mark "res-9" 3 "job-c";
                text "res-1" 5 "job-e" ~rule:true;
              ];
            turns = [ "job-a"; "job-e"; "job-c" ];
          };
          {
            why =
              "of one instant with others, it is among them by the id of the \
               mark job, and not by its own";
            queue =
              [
                text "res-1" 5 "job-z" ~rule:true;
                generation "res-9" 1 "job-c";
                mark "res-1" 1 "job-b";
                generation "res-9" 1 "job-a";
              ];
            turns = [ "job-a"; "job-z"; "job-c" ];
          };
          {
            why = "a mark job that somebody has waits for none, and moves none";
            queue =
              [
                mark "res-1" 1 "job-a" ~status:Running;
                text "res-1" 2 "job-b" ~rule:true;
                text "res-2" 3 "job-c" ~rule:true;
              ];
            turns = [ "job-c"; "job-b" ];
          };
        ];
    }
