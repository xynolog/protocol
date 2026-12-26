open Definitions_examples
open A_follower

let resource = generation_of
let waiting = A_job.pending ~verb:Yield ~resource ~asker ~revision:1 1
let running = A_job.running ~verb:Yield ~resource ~asker ~percentage:(`Int 10)

let cancelled =
  A_job.cancelled ~verb:Yield ~resource ~asker ~percentage:(`Int 10)

let v =
  case "job-asked-to-stop"
    ~about:
      "a job somebody asks to stop is at no end while its holder still has it: \
       its follower gives it as it runs, with who asked, and once the holder \
       has let go of it ends under the code every SDK reports a cancelled job \
       by"
    ~source:
      "contract/JOBS.md § Following a job; definitions/tables/errors/codes.ml \
       job"
    ~lets:[ what_is_to_be_made ]
    ~listening:[ "job:status-requested"; "job:cancel-requested" ]
    (generation
    @ [
        queued waiting;
        announced (running 1 ~revision:2);
        given (running 1 ~revision:2);
        announced (running 1 ~revision:3 ~stop_asked:true);
        given (running 1 ~revision:3 ~stop_asked:true);
        announced (cancelled 1 ~revision:4);
        failed_as "job.cancelled";
        asks_nothing;
      ])
