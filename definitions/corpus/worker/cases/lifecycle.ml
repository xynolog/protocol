open Definitions_examples
open A_worker

let v =
  case "lifecycle"
    ~about:
      "a held job reports progress and checkpoints and then its end, once: \
       every message is global and names the job and the attempt, and the end \
       carries what the worker says it used. The worker's code is told how the \
       job stands, and the worker claims again"
    ~source:"The attempt"
    (let job = held 1 ~revision:2 in
     let reached =
       [
         ("completedUnits", `List [ `String "Person" ]);
         ( "unitCursors",
           `Assoc
             [
               ( "Person",
                 `Assoc
                   [
                     ("next", `Int 5000);
                     ("size", `Int 900);
                     ("found", `Int 9);
                     ("emitted", `Int 7);
                     ("errors", `Int 2);
                   ] );
               ( "Place",
                 `Assoc
                   [
                     ("next", `Int 1200);
                     ("size", `Int 800);
                     ("found", `Int 4);
                     ("emitted", `Int 3);
                     ("errors", `Int 0);
                   ] );
             ] );
       ]
     in
     starts () @ takes "c1" job @ reports job 40
     @ [
         driven "checkpoint" reached; sent "job:checkpoint" (named job @ reached);
       ]
     @ completes job ~also:[ used ] ~found:9
         ~after:
           (done_ 1 ~revision:4 ~says:[ A_job.marks_made 7; A_job.found 9 ])
         ~next:"c2"
     @ [ nothing_waits "c2"; quiet 200 ])
