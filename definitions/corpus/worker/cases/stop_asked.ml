open Definitions_examples
open A_worker

let v =
  case "stop-asked"
    ~about:
      "an announcement that a stop was asked for of the held job is signalled \
       to the work, once, and the worker then lets go of the job, with the \
       units it finished; one of another job is ignored"
    ~source:"Following the job it holds"
    (let job = held 1 ~revision:2 in
     let units = ("completedUnits", `List [ `String "Person" ]) in
     starts () @ takes "c1" job
     @ [
         announced (held 7 ~revision:4 ~stop_asked:true);
         quiet 300;
         announced (held 1 ~revision:3 ~stop_asked:true);
         signalled 1;
         announced (held 1 ~revision:4 ~stop_asked:true ~percentage:(`Int 40));
         quiet 300;
       ]
     @ finishes job Released [ units ] ~after:(cancelled 1 ~revision:5)
         ~next:"c2"
     @ [ nothing_waits "c2"; quiet 200 ])
