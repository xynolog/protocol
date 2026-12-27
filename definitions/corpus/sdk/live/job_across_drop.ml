open Definitions_examples
open A_follower

let v =
  case "job-across-drop"
    ~about:
      "a job's changes reach the client that follows it as passing frames, \
       which a dropped stream loses: the follower asks for the job's status \
       once its stream is open again, and gives the end it was not sent"
    ~source:
      "contract/JOBS.md § Following a job; contract/TRANSPORT-CONTRACT.md § \
       What repairs a passing frame"
    ~listening:[ "job:status-requested" ]
    (marks
    @ [
        queued waiting;
        announced (running 1 ~revision:2 ~percentage:(`Int 10));
        given (running 1 ~revision:2 ~percentage:(`Int 10));
      ]
    @ across_a_drop [ announced (complete 1 ~revision:3) ]
    @ [
        asks_for_the_status ~as_:"s1";
        status ~correlation:"s1" (complete 1 ~revision:3);
        given (complete 1 ~revision:3);
        completes;
        asks_nothing;
      ])
