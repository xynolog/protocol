open Definitions_examples
open A_worker

let v =
  case "claim-timeout"
    ~about:
      "a claim nobody answers is given up after the claim's timeout and \
       reported as a refusal, and is made again after the wait before a client \
       asks again"
    ~source:"Claiming"
    ~timing:[ ("jobClaimTimeoutMs", 300); ("jobAskAgainMs", 900) ]
    (starts ()
    @ [ reports_refusal "bus.timeout"; quiet 300; claims ~anew:true "c2" ]
    @ [ nothing_waits "c2"; quiet 1200 ])
