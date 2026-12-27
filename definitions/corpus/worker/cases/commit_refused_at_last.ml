open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-refused-at-last"
    ~about:
      "a batch sent again can be refused by the record, which fails the commit \
       with its reason; an acknowledgement of the first sending that comes \
       after its time counts for nothing"
    ~timing:[ ("markCommitTimeoutMs", 2000) ]
    (begins ()
    @ [
        commits ();
        sends 1;
        sends 2;
        carried 1 saved;
        A_batch.refused 2;
        fails_as "commit" "bus.rejected";
        quiet 700;
      ]
    @ gives_up ())
