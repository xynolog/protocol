open Definitions_examples
open A_worker
open A_batch

let v =
  case "commit-gateway-unavailable"
    ~about:"a commit whose request the gateway failed to take is sent again"
    ~timing:[ ("markCommitAgainMs", 1000) ]
    (let refuses =
       Xynolog_protocol.Corpus.Case.Backend
         {
           backend = Refuse;
           with_ =
             Some
               [
                 ("wire", `String "POST /bus/emit");
                 ("status", `Int 500);
                 ("body", `Assoc [ ("error", `String "Internal error") ]);
                 ("times", `Int 1);
               ];
           turned_away = None;
         }
     in
     let status = [ ("status", `Int 500) ] in
     begins ()
     @ [
         refuses;
         commits ();
         sends 1 ~status:500;
         Xynolog_protocol.Corpus.Case.Error
           { error = `Assoc (("code", `String "unavailable") :: status) };
         quiet 300;
         sends 2;
         acknowledged 2;
         is_established;
       ]
     @ goes_on ())
