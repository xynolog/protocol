open Definitions_examples
open A_worker

let v =
  case "stop-asked-before"
    ~about:
      "a job given again to the worker that holds it may say already that a \
       stop was asked for: that is signalled to the work as it is handed over"
    ~source:"Following the job it holds"
    (let job = held 1 ~revision:3 ~stop_asked:true in
     starts () @ takes "c1" job
     @ [ signalled 1 ]
     @ finishes job Released [] ~after:(cancelled 1 ~revision:4) ~next:"c2"
     @ [ nothing_waits "c2"; quiet 200 ])
