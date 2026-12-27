open Definitions_examples
open A_worker

let v =
  case "claim-on-refused-announcement"
    ~about:
      "an announcement the worker's transport refuses is still one received: \
       it is stamped as heard, and may have been of any job. It makes a worker \
       that holds nothing claim, earns one more claim while one is in flight, \
       and has a worker that holds a job ask how that job stands"
    ~source:
      "Claiming, § Following the job it holds, § Liveness; \
       definitions/tables/bus/frame_cases.ml"
    ~listening:[ "job:status-requested" ]
    (let unreadable =
       Xynolog_protocol.Corpus.Case.Backend
         {
           backend = Carry;
           with_ =
             Some
               [
                 ( "frame",
                   `Assoc
                     [
                       ("channel", `String "job:announce");
                       ("payload", `String "job-8");
                     ] );
               ];
           turned_away = None;
         }
     in
     let job = held 1 ~revision:2 in
     starts ()
     @ [ nothing_waits "c1"; vitals (); unreadable; claims "c2" ]
     @ [
         vitals ~heard:(variable "heard") ();
         unreadable;
         quiet 300;
         nothing_waits "c2";
         claims "c3";
       ]
     @ takes "c3" job
     @ [
         unreadable;
         asks_for_its_status "q1" 1;
         status ~correlation:"q1" job;
         quiet 300;
       ])
