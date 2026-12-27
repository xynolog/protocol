open Definitions_examples
open A_worker

let v =
  case "stall"
    ~about:
      "a held job that shows no activity for the stall threshold is reported \
       as stalled, and one that keeps reporting is not; an idle worker is \
       never stalled, and neither is one that waits for the answer to its end"
    ~source:"Liveness"
    ~timing:[ ("heldJobStallMs", 600); ("heldJobStallCheckMs", 50) ]
    (let job = held 1 ~revision:2 in
     starts ()
     @ [ nothing_waits "c1"; quiet 900; announced (another 9); claims "c2" ]
     @ takes "c2" job
     @ [ quiet 350 ]
     @ reports job 10
     @ [ quiet 350; stalled 1 ]
     @ ends "s1" job Released []
     @ [ quiet 900 ])
