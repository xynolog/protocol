open Definitions_examples
open A_worker

let v =
  case "end-refused"
    ~about:
      "an end the queue refuses as it was said is said once more as a failure \
       with an error alone: that of a completion is the refusal's words. The \
       worker's code is told of the refusal, and the worker claims again, \
       whatever the answer to the second"
    ~source:"The attempt"
    (let job = held 1 ~revision:2 in
     let second = held 2 ~revision:2 in
     let refusal correlation message =
       refused ~correlation "job:settle-failed" message
     in
     let categories =
       `Assoc
         [ ("found", `Int 9); ("byCategory", `Assoc [ ("Issue", `Int 9) ]) ]
     in
     let units = ("completedUnits", `List [ `String "Person" ]) in
     starts () @ takes "c1" job
     @ ends "s1" job Completed [ ("result", categories) ]
     @ [
         refusal "s1" "the job asked for no categories";
         says "s2" job Failed
           [ ("error", `String "the job asked for no categories") ];
         is_ended "s2" (failed 1 ~revision:3 ~retries:0);
         fails_as "end" "bus.rejected";
         claims "c2";
       ]
     @ takes "c2" second
     @ ends "s3" second Failed [ ("error", `String "no text"); units ]
     @ [
         refusal "s3" "no such unit";
         says "s4" second Failed [ ("error", `String "no text") ];
         refusal "s4" "the queue refused";
         fails_as "end" "bus.rejected";
       ]
     @ finds_nothing "c3"
     @ [ quiet 200 ])
