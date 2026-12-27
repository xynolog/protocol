open Definitions_examples
open A_follower

let v =
  case "job-failed"
    ~about:
      "a job that failed and waits to be tried again is not at its end: its \
       follower gives it as it waits, with why, and follows past that, asking \
       for nothing; one that is not tried again ends the follower, under the \
       code every SDK reports it by and with the class its holder gave it"
    ~source:
      "contract/JOBS.md § Following a job; definitions/tables/errors/codes.ml \
       job"
    ~listening:[ "job:status-requested" ]
    (marks
    @ [
        queued waiting;
        announced (running 1 ~revision:2);
        announced (pending 1 ~revision:3 ~retries:1);
        given (pending 1 ~revision:3 ~retries:1);
        announced (running 1 ~revision:4 ~retries:1);
        given (running 1 ~revision:4 ~retries:1);
        asks_nothing;
        announced (failed 1 ~revision:5);
        fails
          [
            ("code", `String "job.failed");
            ("failureClass", `String "deterministic");
          ];
        asks_nothing;
      ])
