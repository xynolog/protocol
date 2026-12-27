open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-ack-unreadable"
    ~about:
      "an acknowledgement that cannot be read establishes nothing: the worker \
       sends the same batch again, and the commit is established by the \
       acknowledgement of that"
    ~timing:[ ("markCommitAgainMs", 1000) ]
    (begins ()
    @ [
        commits ();
        sends 1;
        carried 1
          [
            ( "response",
              `Assoc
                [
                  ("annotationIds", `List [ `String "ann-1"; `String "ann-2" ]);
                ] );
          ];
        quiet 300;
        sends 2;
        acknowledged 2;
        is_established;
      ]
    @ goes_on ())
