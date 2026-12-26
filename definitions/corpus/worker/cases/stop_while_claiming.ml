open Definitions_examples
open A_worker

let v =
  case "stop-while-claiming"
    ~about:
      "a worker that is told to stop does not wait for the answer to its \
       claim: what that claim was given, the answer to its client's last list \
       shows, and the client lets go of it"
    ~source:"Stopping"
    (let last = A_job.over ~holder:asker 1 in
     starts ()
     @ [
         driven ~as_:"stop" "close" [];
         registers 2 ~as_:(listed ~claims:false []);
         registered 2 ~holds:[ holding 1 ];
         says "s1" (held 1 ~revision:2) Released [];
         is_ended "s1" (waiting 1 ~revision:3 ~last);
         settles "stop" ~returns:`Null;
         quiet 200;
       ])
