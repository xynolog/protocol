open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-refused"
    ~about:
      "a commit the record refuses fails with the record's reason, and is not \
       sent again, since the record has answered"
    (begins ()
    @ [
        commits ();
        sends 1;
        A_batch.refused 1;
        fails_as "commit" "bus.rejected";
        quiet 150;
      ]
    @ gives_up ~error:"the record could not append" ())
