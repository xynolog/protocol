open Definitions_examples
open A_worker

let v =
  case "limits"
    ~about:
      "a client says what each of its workers runs, and says it again when an \
       engine's limits become known or change: one such saying is unanswered \
       at a time, and whatever changed meanwhile is said once more, as it is \
       by then"
    ~source:"Saying who works here"
    (let engine =
       ( "engine",
         `Assoc
           [ ("provider", `String "ollama"); ("model", `String "gemma3:27b") ]
       )
     in
     let limits read =
       ( "limits",
         `Assoc [ ("contextTokens", `Int read); ("maxOutputTokens", `Int 8192) ]
       )
     in
     let as_ read = listed [ engine; limits read ] in
     starts ~says:[ engine ] ()
     @ [
         nothing_waits "c1";
         driven "limits" [ limits 32768 ];
         registers 2 ~as_:(as_ 32768);
         driven "limits" [ limits 65536 ];
         driven "limits" [ limits 131072 ];
         quiet 200;
         registered 2;
         registers 3 ~as_:(as_ 131072);
         registered 3;
       ]
     @ finds_nothing "c2"
     @ [ quiet 200 ])
