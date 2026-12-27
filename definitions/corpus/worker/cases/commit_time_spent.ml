open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-time-spent"
    ~about:
      "a commit is over when its time is: a sending is given only what is left \
       of it, and one that nothing answers in that is the last"
    ~timing:[ ("markCommitTimeoutMs", 2500); ("markCommitAgainMs", 3500) ]
    (begins ()
    @ [
        commits ();
        sends 1;
        nobody_records 1;
        sends 2;
        fails_as "commit" "bus.timeout";
        quiet 700;
      ]
    @ gives_up ())
