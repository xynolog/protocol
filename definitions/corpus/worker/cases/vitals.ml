open Definitions_examples
open A_worker

let v =
  case "vitals"
    ~about:
      "a worker can say when it last heard of a job that waits, claimed, was \
       active and ended an attempt, what it holds and since when, and how many \
       jobs it has completed"
    ~source:"Liveness"
    (let tagging =
       [
         ("motivation", `String "tagging");
         ("schemaId", `String "irac");
         ("categories", `List [ `String "Issue" ]);
       ]
     in
     let heard = variable "heard" and claimed = variable "claimedAt" in
     let some = variable "_" in
     let job = held 1 ~revision:2 in
     starts ()
     @ [
         nothing_waits "c1";
         vitals ();
         announced (another 8 ~asked:tagging);
         announced (another 9);
         claims "c2";
       ]
     @ takes "c2" job
     @ [
         vitals ~heard ~claimed ~active:some
           ~holds:
             (`Assoc
                [
                  ("jobId", `String "job-1");
                  ("type", `String "mark");
                  ("since", some);
                ])
           ();
       ]
     @ completes job ~found:0
         ~after:
           (done_ 1 ~revision:3 ~says:[ A_job.marks_made 0; A_job.found 0 ])
         ~next:"c3"
     @ [
         nothing_waits "c3";
         vitals ~heard ~claimed ~active:some ~finished:some ~completed:1 ();
         quiet 200;
       ])
