open Definitions_examples
open A_worker
open A_batch

let v =
  case "job-trace-elsewhere"
    ~about:
      "a held job sends every message in its own trace, whatever trace the \
       code sending it is in: its progress, a commit and its end, each sent \
       from code running in another trace, are sent in the job's"
    ~source:"Traces" ~telemetry:Recorded
    (let elsewhere =
       ( "continuing",
         `String "00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01" )
     in
     begins ~traced:false ()
     @ reports job 40 ~says:[ elsewhere ]
     @ [
         commits ~also:[ elsewhere ] ();
         sends 1;
         quiet 150;
         acknowledged 1;
         is_established;
       ]
     @ ends "s1" job Completed ~unsaid:[ elsewhere ]
         [ ("result", `Assoc [ ("found", `Int 2) ]) ]
     @ (let after = done_ 1 ~revision:3 in
        [ is_ended "s1" after; is_told after ])
     @ finds_nothing "c2"
     @ [ quiet 200 ])
