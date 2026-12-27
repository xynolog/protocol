open Definitions_examples
open A_worker

let v =
  case "malformed-reply"
    ~about:
      "a reply to a claim that names no job is refused where it arrives, never \
       held, and the worker goes on claiming"
    ~source:"Claiming"
    (starts ()
    @ [
        turned_away "job:claimed" ~correlation:"c1"
          [
            ( "response",
              `Assoc
                [
                  ( "job",
                    `Assoc
                      [
                        ("status", `String "running");
                        ("params", `Assoc [ ("resourceId", resource) ]);
                      ] );
                ] );
          ];
        reports_unreadable;
        quiet 300;
        announced (another 9);
      ]
    @ finds_nothing "c2"
    @ [ quiet 200 ])
