open Definitions_examples
open A_worker

let v =
  case "no-longer-held"
    ~about:
      "that its attempt is over, or that the queue has let go of the job, is \
       signalled to the work of a worker that did not end it: it says its end \
       as ever, and is told how the job stands. What says less than the worker \
       knows of the job is ignored"
    ~source:"Following the job it holds"
    (let job = held 1 ~revision:4 in
     let second = held 2 ~revision:2 in
     let last = A_job.over ~holder:asker 1 in
     starts () @ takes "c1" job
     @ [ announced (waiting 1 ~revision:3); quiet 200 ]
     @ [ announced (waiting 1 ~revision:5 ~last); signalled 1 ]
     @ ends "s1" job Completed [ ("result", `Assoc [ ("found", `Int 2) ]) ]
     @ (let stands = waiting 1 ~revision:5 ~last in
        [
          is_ended "s1" ~accepted:false stands;
          is_told ~accepted:false stands;
          claims "c2";
        ])
     @ takes "c2" second
     @ [ let_go "job-2"; signalled 2 ]
     @ ends "s2" second Released []
     @ [
         refused ~correlation:"s2" ~code:"not-found" "job:settle-failed"
           "Job not found";
         fails_as "end" "bus.not-found";
       ]
     @ finds_nothing "c3"
     @ [ quiet 200 ])
