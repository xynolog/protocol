open Definitions_examples
open A_follower

let v =
  case "job-refused-announcement"
    ~about:
      "an announcement that the follower's reading refuses may be of its job: \
       the follower takes nothing from it, asks for the job's status, once, \
       and goes on following from what that says"
    ~source:
      "contract/JOBS.md § Following a job; \
       definitions/tables/bus/frame_cases.ml"
    ~listening:[ "job:status-requested" ]
    (marks
    @ [
        queued waiting;
        given waiting;
        Backend
          {
            backend = Carry;
            with_ =
              Some
                [
                  ( "frame",
                    `Assoc
                      [
                        ("channel", `String "job:announce");
                        ( "payload",
                          `Assoc [ ("job", snd (complete 1 ~revision:3)) ] );
                      ] );
                ];
            turned_away = None;
          };
        asks_for_the_status ~as_:"s1";
        status ~correlation:"s1" (running 1 ~revision:2);
        given (running 1 ~revision:2);
        asks_nothing;
        announced (complete 1 ~revision:3);
        given (complete 1 ~revision:3);
        completes;
        asks_nothing;
      ])
