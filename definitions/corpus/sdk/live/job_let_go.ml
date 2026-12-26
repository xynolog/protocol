open Definitions_examples
open A_follower

let v =
  case "job-let-go"
    ~about:
      "an announcement that names a job and gives none says that the queue has \
       let go of it: its follower asks for the job's status, and ends as not \
       found when the queue says so too; another job's ends nothing"
    ~source:"contract/JOBS.md § Following a job, § job:announce"
    ~listening:[ "job:status-requested" ]
    (marks
    @ [
        queued waiting;
        given waiting;
        let_go "job-2";
        asks_nothing;
        let_go "job-1";
        asks_for_the_status ~as_:"s1";
        not_found ~correlation:"s1";
        failed_as "bus.not-found";
        asks_nothing;
      ])
