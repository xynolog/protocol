open Definitions_examples
open A_worker

let v =
  case "stop-unanswered"
    ~about:
      "a stop says each thing once, and waits for each answer no longer than \
       for a claim's: what it could not say, the program's next start finds"
    ~source:"Stopping"
    ~timing:[ ("jobClaimTimeoutMs", 400); ("jobAskAgainMs", 200) ]
    (starts ()
    @ [
        nothing_waits "c1";
        driven ~as_:"stop" "close" [];
        registers 2 ~as_:(listed ~claims:false []);
        settles "stop" ~returns:`Null;
        quiet 900;
      ])
