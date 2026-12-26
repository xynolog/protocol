open Definitions_examples
open A_worker

let v =
  case "stop-while-held"
    ~about:
      "a worker that is told to stop is listed as one that takes no more, and \
       then lets go of the job it holds, which waits for somebody again and \
       has spent no retry"
    ~source:"Stopping"
    (let job = held 1 ~revision:2 in
     let last = A_job.over ~holder:asker 1 in
     starts () @ takes "c1" job
     @ [
         driven ~as_:"stop" "close" [];
         registers 2 ~as_:(listed ~claims:false []);
         registered 2 ~holds:[ holding 1 ];
         says "s1" job Released [];
         is_ended "s1" (waiting 1 ~revision:3 ~last);
         settles "stop" ~returns:`Null;
         quiet 200;
       ])
