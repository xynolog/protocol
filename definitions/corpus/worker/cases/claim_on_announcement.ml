open Definitions_examples
open A_worker

let v =
  case "claim-on-announcement"
    ~about:
      "an announcement of a job that waits and that the worker takes makes it \
       claim, and so does one that says it holds a job which it is not doing; \
       one of a job it does not take, or that somebody else holds, does not"
    ~source:"Claiming"
    (let tagging =
       [
         ("motivation", `String "tagging");
         ("schemaId", `String "irac");
         ("categories", `List [ `String "Issue" ]);
       ]
     in
     let job = held 1 ~revision:2 in
     starts ()
     @ [
         nothing_waits "c1";
         announced (another 8 ~asked:tagging);
         announced (A_job.running 7 ~revision:2);
         quiet 300;
         announced (another 9);
       ]
     @ finds_nothing "c2"
     @ [ quiet 200; announced job; claims "c3" ]
     @ takes "c3" job
     @ [ quiet 200 ])
