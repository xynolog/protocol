open Definitions_examples
open A_follower

let v =
  case "job-cancelled-unheard"
    ~about:
      "a job cancelled while nothing reached the client that follows it: the \
       follower asks for the job's status once its stream is open again, and a \
       status of cancelled ends it, under the code every SDK reports it by"
    ~source:
      "contract/JOBS.md § Following a job; definitions/tables/errors/codes.ml \
       job"
    ~listening:[ "job:status-requested" ]
    (marks
    @ [ queued waiting; given waiting ]
    @ across_a_drop [ announced (cancelled 1 ~revision:2) ]
    @ [
        asks_for_the_status ~as_:"s1";
        status ~correlation:"s1" (cancelled 1 ~revision:2);
        failed_as "job.cancelled";
        asks_nothing;
      ])
