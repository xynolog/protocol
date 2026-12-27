open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-given-up"
    ~about:
      "a commit that would have to wait past its time before it is sent again \
       is not: it fails as it was last answered"
    ~timing:[ ("markCommitTimeoutMs", 20000); ("markCommitAgainMs", 60000) ]
    (begins ()
    @ [
        commits ();
        sends 1;
        nobody_records 1;
        fails_as "commit" "bus.peer-unavailable";
        quiet 700;
      ]
    @ gives_up ())
