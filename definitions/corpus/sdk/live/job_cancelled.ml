open Definitions_examples
open A_follower

let v =
  case "job-cancelled"
    ~about:
      "a job somebody cancels ends its follower as it is announced, under the \
       code every SDK reports it by, and the follower asks for nothing"
    ~source:
      "contract/JOBS.md § Following a job; definitions/tables/errors/codes.ml \
       job"
    ~listening:[ "job:status-requested" ]
    (marks
    @ [
        queued waiting;
        given waiting;
        announced (cancelled 1 ~revision:2);
        failed_as "job.cancelled";
        asks_nothing;
      ])
