open Definitions_examples
open A_worker

let v =
  case "held-before"
    ~about:
      "of the jobs its account's workers hold, a client ends each that was \
       claimed by a worker it has not, for the run of its program that claimed \
       it is over: it says that the attempt failed, and its workers claim once \
       that is answered"
    ~source:"Saying who works here"
    (let earlier = holding ~worker:(`String "of-an-earlier-run") ~attempt:2 7 in
     [
       driven "claim" [ ("accepts", `List [ highlights ]) ];
       registers 1;
       registered 1 ~holds:[ earlier ];
       sent ~correlation:"s1" "job:settle"
         [
           ("jobId", `String "job-7");
           ("attempt", `Int 2);
           ("outcome", `String "failed");
           ( "error",
             `String
               "The program that was doing this job ended without saying how \
                it went." );
           ("failureClass", `String "transient");
         ];
       quiet 200;
       is_ended "s1" (failed 7 ~revision:5);
     ]
     @ finds_nothing "c1"
     @ [ quiet 200 ])
