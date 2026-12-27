open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-empty"
    ~about:
      "a batch of no annotations is no commit: nothing is sent, and the \
       worker's commit succeeds"
    (begins ()
    @ [
        driven "commit" [ ("resourceId", resource); ("annotations", `List []) ];
        quiet 150;
      ]
    @ goes_on ())
