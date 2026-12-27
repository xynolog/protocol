open Definitions_examples
open A_worker

let v =
  case "none-pending"
    ~about:
      "that nothing waits is no fault: the worker reports it to nobody, and \
       does not ask again"
    ~source:"Claiming"
    ~timing:[ ("jobAskAgainMs", 200) ]
    (starts () @ [ nothing_waits "c1"; quiet 900 ])
