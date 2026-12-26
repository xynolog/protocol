open Definitions_examples
open A_follower

let v =
  case "job-given-back"
    ~about:
      "a job whose holder gave it back waits for somebody again, and whoever \
       takes it is in a new attempt: its follower gives each, and follows to \
       the end, asking for nothing"
    ~source:"contract/JOBS.md § Following a job, § job:settle"
    ~listening:[ "job:status-requested" ]
    (let last = A_job.over 1 in
     marks
     @ [
         queued waiting;
         announced (running 1 ~revision:2);
         given (running 1 ~revision:2);
         announced (pending 1 ~revision:3 ~last);
         given (pending 1 ~revision:3 ~last);
         announced (running 1 ~revision:4 ~attempt:2 ~last);
         given (running 1 ~revision:4 ~attempt:2 ~last);
         asks_nothing;
         announced (complete 1 ~revision:5 ~attempt:2);
         given (complete 1 ~revision:5 ~attempt:2);
         completes;
         asks_nothing;
       ])
