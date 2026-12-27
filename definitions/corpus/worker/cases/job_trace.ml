open Definitions_examples
open A_worker

let v =
  case "job-trace"
    ~about:
      "each job a worker runs has a trace of its own: no two of its claims are \
       in one trace, none is in the trace of a job it did not hand over, and a \
       job is run in the trace of the claim that handed it over"
    ~source:"Traces" ~telemetry:Recorded
    (let first = held 1 ~revision:2 in
     let second = held 2 ~resource:(variable "r2") ~revision:2 in

     let error = "the model timed out" in
     starts () @ takes "c1" first @ reports first 40
     @ completes first ~found:9
         ~after:
           (done_ 1 ~revision:3 ~says:[ A_job.marks_made 7; A_job.found 9 ])
         ~next:"c2"
     @ takes "c2" second @ reports second 40
     @ finishes second Failed ~settle:"s2"
         [
           ("error", `String error);
           ("failureClass", `String "transient");
           ("completedUnits", `List [ `String "Person" ]);
         ]
         ~after:
           (waiting 2 ~resource:(variable "r2") ~revision:3 ~retries:1
              ~last:(A_job.over ~holder:asker ~error 1))
         ~next:"c3"
     @ [ nothing_waits "c3"; quiet 200 ])
