open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-stop-asked"
    ~about:
      "a stop asked of the job ends no commit: the batch that waits for the \
       record is committed, and then the worker lets go of the job"
    ~source:"The attempt"
    (begins ()
    @ [
        commits ();
        sends 1;
        announced (held 1 ~revision:3 ~stop_asked:true);
        signalled 1;
        quiet 150;
        acknowledged 1;
        is_established;
      ]
    @ finishes job Released
        [ ("completedUnits", `List [ `String "Person" ]) ]
        ~after:(cancelled 1 ~revision:4) ~next:"c2"
    @ [ nothing_waits "c2"; quiet 200 ])
