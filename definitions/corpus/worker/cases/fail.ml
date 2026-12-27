open Definitions_examples
open A_worker

let v =
  case "fail"
    ~about:
      "a failure carries its error, its class, its checkpoint and what the \
       worker says it used, and says nothing of whether the job is tried \
       again: the answer does, by the job as it stands"
    ~source:"The attempt"
    (let job = held 1 ~revision:2 in
     let error = "the model timed out" in
     let reached = ("completedUnits", `List [ `String "Person" ]) in
     let withheld = held 2 ~revision:4 in
     starts () @ takes "c1" job
     @ finishes job Failed ~also:[ used ]
         [
           ("error", `String error);
           ("failureClass", `String "transient");
           reached;
         ]
         ~after:
           (waiting 1 ~revision:3 ~retries:1
              ~last:(A_job.over ~holder:asker ~error 1))
         ~next:"c2"
     @ takes "c2" withheld
     @ finishes withheld Failed ~settle:"s2"
         [
           ("error", `String "The provider withheld its answer: refusal");
           ("failureClass", `String "withheld");
         ]
         ~after:
           (failed 2 ~revision:5 ~retries:0
              ~error:"The provider withheld its answer: refusal")
         ~next:"c3"
     @ [ nothing_waits "c3"; quiet 200 ])
