open Definitions_examples
open A_worker

let v =
  case "stop-missed"
    ~about:
      "a worker that holds a job asks how it stands once its stream is open \
       again and its client's list is answered, and so learns of a stop asked \
       for meanwhile"
    ~source:"Following the job it holds" ~listening:[ "job:status-requested" ]
    (let job = held 1 ~revision:2 in
     starts () @ takes "c1" job @ reopens
     @ [
         registers 2;
         registered 2 ~holds:[ holding 1 ];
         asks_for_its_status "q1" 1;
         status ~correlation:"q1" (held 1 ~revision:3 ~stop_asked:true);
         signalled 1;
       ]
     @ finishes job Released [] ~after:(cancelled 1 ~revision:4) ~next:"c2"
     @ [ nothing_waits "c2"; quiet 200 ])
