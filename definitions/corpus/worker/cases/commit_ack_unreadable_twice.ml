open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-ack-unreadable-twice"
    ~about:
      "the second answer that cannot be read fails the commit, whatever came \
       between the two: here the gateway's word that nobody records \
       annotations"
    ~timing:[ ("markCommitAgainMs", 100) ]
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
        sends 2;
        nobody_records 2;
        sends 3;
        carried 3 saved ~beside:[ ("addedByALaterGateway", `Bool true) ];
        fails_as "commit" "error";
        quiet 400;
      ]
    @ gives_up ())
