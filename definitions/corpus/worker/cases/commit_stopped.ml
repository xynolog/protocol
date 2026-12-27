open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-stopped"
    ~about:
      "a worker that is told to stop while a commit waits for its answer does \
       not wait with it: it lets go of the job, the commit fails, and nothing \
       more is sent"
    ~source:"Stopping"
    ~timing:[ ("markCommitAgainMs", 100) ]
    (begins ()
    @ [
        commits ();
        sends 1;
        driven ~as_:"stop" "close" [];
        registers 2 ~as_:(listed ~claims:false []);
        registered 2 ~holds:[ holding 1 ];
        says "s1" job Released [];
        is_ended "s1" (waiting 1 ~revision:3 ~last:(A_job.over ~holder:asker 1));
        fails_as "commit" "bus.closed";
        settles "stop" ~returns:`Null;
        quiet 400;
      ])
