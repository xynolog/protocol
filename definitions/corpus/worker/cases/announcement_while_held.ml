open Definitions_examples
open A_worker

let v =
  case "announcement-while-held"
    ~about:
      "an announcement of another job that arrives while a job is held causes \
       no claim; the worker claims once its end is answered"
    ~source:"Claiming"
    (let job = held 1 ~revision:2 in
     starts () @ takes "c1" job
     @ [ announced (another 9); announced job; quiet 300 ]
     @ completes job ~after:(done_ 1 ~revision:3) ~next:"c2"
     @ [ nothing_waits "c2"; quiet 200 ])
