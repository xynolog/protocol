open Definitions_examples
open A_worker

let v =
  case "job-trace-untraced"
    ~about:
      "a held job states a trace even where no tracer is installed: each job \
       whose reply carried no trace sends its messages in a fresh trace of its \
       own, unsampled, which is no other job's"
    ~source:"Traces; contract/EVENT-BUS.md § Trace context on a relayed frame"
    (let first = held 1 ~revision:2 in
     let second = held 2 ~resource:(variable "r2") ~revision:2 in

     starts ()
     @ takes ~traced:false "c1" first
     @ reports first 40
     @ completes first ~found:9
         ~after:
           (done_ 1 ~revision:3 ~says:[ A_job.marks_made 7; A_job.found 9 ])
         ~next:"c2"
     @ takes ~traced:false "c2" second
     @ reports second 40
     @ completes second ~settle:"s2"
         ~after:(done_ 2 ~resource:(variable "r2") ~revision:3)
         ~next:"c3"
     @ [ nothing_waits "c3"; quiet 200 ])
