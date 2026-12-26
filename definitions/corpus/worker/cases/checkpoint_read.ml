open Definitions_examples
open A_worker

let v =
  case "checkpoint-read"
    ~about:
      "a claimed job's finished units and cursors are the checkpoint earlier \
       attempts left, a finished unit's cursor among them, and a worker holds \
       them as the job states them"
    ~source:"The claimed job"
    (let cursor next size found emitted errors : Yojson.Safe.t =
       `Assoc
         [
           ("next", `Int next);
           ("size", `Int size);
           ("found", `Int found);
           ("emitted", `Int emitted);
           ("errors", `Int errors);
         ]
     in
     let reached =
       [
         ("completedUnits", `List [ `String "Person" ]);
         ( "unitCursors",
           `Assoc
             [
               ("Person", cursor 5000 900 9 7 2);
               ("Place", cursor 1200 800 4 3 1);
             ] );
       ]
     in
     starts ()
     @ takes "c1" (held 1 ~revision:7 ~retries:1 ~reached)
     @ [ quiet 200 ])
