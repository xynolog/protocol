open Definitions_examples
open A_worker

let v =
  case "resource-job"
    ~about:
      "a job that yields a resource is given with what it is to be made from \
       beside it, and the worker holds that context with the rest of what was \
       asked"
    ~source:"The claimed job, § The attempt"
    (let context = A_resource.context in
     let job = held 1 ~verb:Yield ~asked:A_resource.asked ~revision:2 in
     let error = "the model timed out" in
     starts ~accepts:[ A_resource.wanted ] ()
     @ takes "c1" ~context job @ reports job 40
     @ finishes job Failed
         [ ("error", `String error); ("failureClass", `String "transient") ]
         ~after:
           (A_job.pending 1 ~verb:Yield ~resource ~asker ~asked:A_resource.asked
              ~retries:1 ~revision:4
              ~last:(A_job.over ~holder:asker ~error 1))
         ~next:"c2"
     @ [ nothing_waits "c2"; quiet 200 ])
