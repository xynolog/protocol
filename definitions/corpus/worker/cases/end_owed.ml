open Definitions_examples
open A_worker

let v =
  case "end-owed"
    ~about:
      "a worker outlives its client: an end that was not answered before the \
       client closed is said by the next client the program gives the worker \
       to, before it claims, and the job the queue shows it to hold is its own"
    ~source:"The attempt"
    (let job = held 1 ~revision:2 in
     let result = [ ("result", `Assoc [ ("found", `Int 2) ]) ] in
     let client = "clientId2" in
     starts () @ takes "c1" job
     @ ends "s1" job Completed result
     @ opens ~client ()
     @ [
         fails_as "end" "bus.closed";
         driven "claim" [];
         registers ~client ~run:"later" 1;
         registered ~run:"later" 1 ~holds:[ holding 1 ];
         says ~client "s2" job Completed result;
         quiet 200;
         is_ended "s2" (done_ 1 ~revision:3);
       ]
     @ finds_nothing ~client "c2"
     @ [ quiet 200 ])
