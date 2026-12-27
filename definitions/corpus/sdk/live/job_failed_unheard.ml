open Definitions_examples
open A_follower

let v =
  case "job-failed-unheard"
    ~about:
      "a job that fails while nothing reaches the client that follows it: the \
       follower asks for the job's status once its stream is open again, and a \
       status of failed ends it as the announcement would have, under the code \
       every SDK reports it by and with the class the status states"
    ~source:
      "contract/JOBS.md § Following a job; definitions/tables/errors/codes.ml \
       job"
    ~listening:[ "job:status-requested" ]
    (marks
    @ [ queued waiting; given waiting ]
    @ across_a_drop [ announced (failed 1 ~revision:5) ]
    @ [
        asks_for_the_status ~as_:"s1";
        status ~correlation:"s1" (failed 1 ~revision:5);
        fails
          [
            ("code", `String "job.failed");
            ("failureClass", `String "deterministic");
          ];
        asks_nothing;
      ])
