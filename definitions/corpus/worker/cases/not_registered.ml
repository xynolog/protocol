open Definitions_examples
open A_worker

let v =
  case "not-registered"
    ~about:
      "a claim refused because the queue has no such worker is no fault: the \
       client says again which workers it runs, and the worker claims once \
       that is answered. A claim refused so right after is reported, and waits \
       for the worker's next idle moment"
    ~source:"Claiming"
    ~timing:[ ("jobAskAgainMs", 200) ]
    (let unknown correlation =
       refused ~correlation ~code:"not-registered" "job:claim-failed"
         "No such worker"
     in
     starts ()
     @ [ unknown "c1"; registers 2; registered 2 ]
     @ finds_nothing "c2"
     @ [ quiet 200; announced (another 9); claims "c3"; unknown "c3" ]
     @ [ registers 3; registered 3; claims "c4"; unknown "c4" ]
     @ [ reports_refusal "bus.not-registered"; quiet 600 ])
