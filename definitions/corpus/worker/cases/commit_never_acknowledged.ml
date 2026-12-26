open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-never-acknowledged"
    ~about:
      "a commit that nothing answers is sent twice and no more, and fails as a \
       request whose time has passed"
    ~timing:[ ("markCommitTimeoutMs", 1000) ]
    (begins ()
    @ [
        commits (); sends 1; sends 2; fails_as "commit" "bus.timeout"; quiet 700;
      ]
    @ gives_up ())
