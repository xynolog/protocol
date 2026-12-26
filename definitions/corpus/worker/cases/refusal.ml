open Definitions_examples
open A_worker

let v =
  case "refusal"
    ~about:
      "a claim refused for any other reason than that nothing waits is \
       reported with its code. One that may yet be answered is made again \
       after the wait before a client asks again, and any other at the \
       worker's next idle moment"
    ~source:"Claiming"
    ~timing:[ ("jobAskAgainMs", 600) ]
    (starts ()
    @ [
        refused ~correlation:"c1" "job:claim-failed" "the queue refused";
        reports_refusal "bus.rejected";
        quiet 900;
        announced (another 9);
        claims "c2";
        refused ~correlation:"c2" ~code:"peer-unavailable" "job:claim-failed"
          "the record does not answer";
        reports_refusal "bus.peer-unavailable";
        quiet 200;
        claims "c3";
        nothing_waits "c3";
        quiet 900;
      ])
