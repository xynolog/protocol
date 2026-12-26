open Definitions_examples
open A_worker

let v =
  case "registration-refused"
    ~about:
      "a client whose list of workers was not taken reports it, and says it \
       again after the wait before a client asks again if it may yet be \
       answered, and otherwise when its stream is next open. No worker claims \
       until its list is answered"
    ~source:"Saying who works here"
    ~timing:[ ("jobAskAgainMs", 600) ]
    (let refused_as number ?code message =
       refused
         ~correlation:(Printf.sprintf "run-%d" number)
         ?code "job:register-workers-failed" message
     in
     [
       driven "claim" [ ("accepts", `List [ highlights ]) ];
       registers 1;
       refused_as 1 ~code:"peer-unavailable" "the queue is not connected";
       reports_refusal "bus.peer-unavailable";
       announced (another 9);
       quiet 200;
       registers 2;
       refused_as 2 "the list was refused";
       reports_refusal "bus.rejected";
       announced (another 9);
       quiet 900;
     ]
     @ reopens
     @ [ registers 3; registered 3 ]
     @ finds_nothing "c1"
     @ [ quiet 200 ])
