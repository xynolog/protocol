open Definitions_examples
open A_worker

let v =
  case "end-said-again"
    ~about:
      "an end that may yet be answered is said again until it is, each time as \
       a request of its own: the worker holds its job until then, and claims \
       no other"
    ~source:"The attempt"
    ~timing:[ ("jobClaimTimeoutMs", 500); ("jobAskAgainMs", 900) ]
    (let job = held 1 ~revision:2 in
     let result = [ ("result", `Assoc [ ("found", `Int 2) ]) ] in
     let after = done_ 1 ~revision:3 in
     starts () @ takes "c1" job
     @ ends "s1" job Completed result
     @ [
         refused ~correlation:"s1" ~code:"peer-unavailable" "job:settle-failed"
           "the record does not answer";
         announced (another 9);
         quiet 300;
         says ~anew:true "s2" job Completed result;
         says ~anew:true "s3" job Completed result;
         is_ended "s3" after;
         is_told after;
       ]
     @ finds_nothing "c2"
     @ [ quiet 200 ])
