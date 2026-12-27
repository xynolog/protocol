open Definitions_examples
open A_follower

let v =
  case "job-created"
    ~about:
      "a follower gives its job first as the queue made it, in answer to \
       job:create, ahead of an announcement of it that reached the client \
       before that answer did, and each later copy after it"
    ~source:"contract/JOBS.md § Following a job" ~listening:[]
    (marks
    @ [
        announced (running 1 ~revision:2);
        queued waiting;
        given waiting;
        given (running 1 ~revision:2);
        announced (complete 1 ~revision:3);
        given (complete 1 ~revision:3);
        completes;
        asks_nothing;
      ])
