open Definitions_examples
open A_follower

let v =
  case "job-announced"
    ~about:
      "the queue announces each change of a job, and its follower gives the \
       job as it stands at each, and last as it is done, asking for nothing; \
       of an announcement it was told already, and of another job's, it says \
       nothing"
    ~source:"contract/JOBS.md § Following a job, § job:announce"
    ~listening:[ "job:status-requested" ]
    (marks
    @ [
        queued waiting;
        given waiting;
        announced (running 1 ~revision:2);
        given (running 1 ~revision:2);
        announced (running 1 ~revision:3 ~percentage:(`Int 40));
        given (running 1 ~revision:3 ~percentage:(`Int 40));
        announced (running 1 ~revision:2);
        announced (complete 2 ~revision:3);
        asks_nothing;
        announced (complete 1 ~revision:4 ~percentage:(`Int 40));
        given (complete 1 ~revision:4 ~percentage:(`Int 40));
        completes;
        asks_nothing;
      ])
