open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-ack-lost"
    ~about:
      "when no acknowledgement arrives, the worker sends the same batch again, \
       as a request of its own, and asks nothing; acknowledged, the commit is \
       established"
    ~timing:[ ("markCommitTimeoutMs", 1500) ]
    (begins ()
    @ [ commits (); sends 1; sends 2; acknowledged 2; is_established ]
    @ goes_on ())
