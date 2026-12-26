open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-peer-unavailable"
    ~about:
      "while nobody records annotations, which is the gateway's word and not \
       the record's, the worker sends the batch again each time it has waited, \
       until the record answers, and each time in the job's trace"
    ~telemetry:Recorded
    ~timing:[ ("markCommitAgainMs", 1000) ]
    (begins ~traced:false ()
    @ [
        commits ();
        sends 1;
        nobody_records 1;
        quiet 300;
        sends 2;
        nobody_records 2;
        sends 3;
        acknowledged 3;
        is_established;
      ]
    @ goes_on ())
