open Definitions_examples
open A_worker

let v =
  case "one-claim-in-flight"
    ~about:
      "one claim is in flight at a time: announcements that arrive before it \
       is answered earn one more claim between them, made when it is answered \
       with no job"
    ~source:"Claiming"
    (starts ()
    @ [
        announced (another 8);
        announced (another 9);
        quiet 300;
        nothing_waits "c1";
      ]
    @ finds_nothing "c2"
    @ [ quiet 300 ])
