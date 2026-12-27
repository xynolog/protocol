open Definitions_examples
open A_worker

let v =
  case "stop-while-ending"
    ~about:
      "a worker that is told to stop while it says how its attempt ended says \
       nothing else of it, and waits for that answer"
    ~source:"Stopping"
    (let job = held 1 ~revision:2 in
     let after = done_ 1 ~revision:3 in
     starts () @ takes "c1" job
     @ ends "s1" job Completed [ ("result", `Assoc [ ("found", `Int 2) ]) ]
     @ [
         driven ~as_:"stop" "close" [];
         registers 2 ~as_:(listed ~claims:false []);
         registered 2 ~holds:[ holding 1 ];
         quiet 200;
         is_ended "s1" after;
         is_told after;
         settles "stop" ~returns:`Null;
         quiet 200;
       ])
