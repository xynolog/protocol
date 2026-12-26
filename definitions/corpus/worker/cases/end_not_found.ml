open Definitions_examples
open A_worker

let v =
  case "end-not-found"
    ~about:
      "the end of a job that the queue no longer has is an end all the same: \
       the worker says nothing more of it, and claims again"
    ~source:"The attempt"
    (let job = held 1 ~revision:2 in
     starts () @ takes "c1" job
     @ ends "s1" job Completed [ ("result", `Assoc [ ("found", `Int 2) ]) ]
     @ [
         refused ~correlation:"s1" ~code:"not-found" "job:settle-failed"
           "Job not found";
         fails_as "end" "bus.not-found";
       ]
     @ finds_nothing "c2"
     @ [ quiet 200 ])
