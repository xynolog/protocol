open Definitions_examples
open A_follower

let resource = generation_of
let waiting = A_job.pending ~verb:Yield ~resource ~asker ~revision:1 1
let running = A_job.running ~verb:Yield ~resource ~asker

let v =
  case "job-stalled"
    ~about:
      "a generation that runs and says nothing: its follower gives up on it \
       once its stall deadline has passed with nothing heard, asks for that \
       job to be stopped, by its id and no other, and ends as stalled, under \
       the code every SDK reports it by; the deadline the caller stated is not \
       sent to the knowledge base"
    ~source:
      "contract/JOBS.md § Following a job; definitions/tables/errors/codes.ml \
       job"
    ~lets:[ what_is_to_be_made ]
    ~listening:[ "job:status-requested"; "job:cancel-requested" ]
    (generation ~stall_deadline:2000
    @ [
        queued waiting;
        announced (running 1 ~revision:2 ~percentage:(`Int 10));
        given (running 1 ~revision:2 ~percentage:(`Int 10));
        Bus_fetch
          {
            fetch = "job:cancel-requested";
            payload = Some (`Assoc [ ("jobId", `String "job-1") ]);
            as_ = "k1";
          };
        failed_as "job.stalled";
        emitted ~correlation:"k1" "job:cancel-ok"
          [
            ( "response",
              `Assoc
                [
                  ("accepted", `Bool true);
                  ( "job",
                    snd
                      (running 1 ~revision:3 ~percentage:(`Int 10)
                         ~stop_asked:true) );
                ] );
          ];
        asks_nothing;
      ])
