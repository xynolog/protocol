open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-forbidden"
    ~about:
      "a commit the gateway refuses, for a reason that sending again cannot \
       mend, fails with it and is not sent again"
    ~timing:[ ("markCommitAgainMs", 100) ]
    (let refuses =
       Xynolog_protocol.Corpus.Case.Backend
         {
           backend = Refuse;
           with_ =
             Some
               [
                 ("wire", `String "POST /bus/emit");
                 ("status", `Int 403);
                 ( "body",
                   `Assoc [ ("error", `String "Not this principal's to send") ]
                 );
                 ("times", `Int 1);
               ];
           turned_away = None;
         }
     in
     let status = [ ("status", `Int 403) ] in
     begins ()
     @ [
         refuses;
         commits ();
         sends 1 ~status:403;
         Xynolog_protocol.Corpus.Case.Error
           { error = `Assoc (("code", `String "forbidden") :: status) };
         fails_as "commit" "forbidden" ~more:status;
         quiet 400;
       ]
     @ gives_up ())
