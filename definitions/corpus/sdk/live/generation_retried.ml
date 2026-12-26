open Definitions_examples
open A_follower

let resource = generation_of
let waiting = A_job.pending ~verb:Yield ~resource ~asker ~revision:1 1
let running = A_job.running ~verb:Yield ~resource ~asker
let pending = A_job.pending ~verb:Yield ~resource ~asker

let complete =
  A_job.complete ~verb:Yield ~resource ~asker
    ~says:[ A_job.resource_made "res-made" ]

let v =
  case "generation-retried"
    ~about:
      "a generation that failed and waits to be tried again is not at its end, \
       as a mark job is not: its follower gives it as it waits, as it is tried \
       again, and as it is done, with the resource that was made"
    ~source:"contract/JOBS.md § Following a job" ~lets:[ what_is_to_be_made ]
    ~listening:[ "job:status-requested"; "job:cancel-requested" ]
    (generation ~stall_deadline:60000
    @ [
        queued waiting;
        announced (running 1 ~revision:2);
        announced (pending 1 ~revision:3 ~retries:1);
        given (pending 1 ~revision:3 ~retries:1);
        announced (running 1 ~revision:4 ~retries:1 ~percentage:(`Int 40));
        given (running 1 ~revision:4 ~retries:1 ~percentage:(`Int 40));
        announced (complete 1 ~revision:5 ~retries:1);
        given (complete 1 ~revision:5 ~retries:1);
        completes;
        asks_nothing;
      ])
