open Definitions_examples
open A_worker

let v =
  case "stop-while-idle"
    ~about:
      "a worker that is told to stop while it holds nothing is listed as one \
       that takes no more, and says nothing else"
    ~source:"Stopping"
    (starts ()
    @ [
        nothing_waits "c1";
        driven ~as_:"stop" "close" [];
        registers 2 ~as_:(listed ~claims:false []);
        registered 2;
        settles "stop" ~returns:`Null;
        quiet 200;
      ])
