(* The processes a suite starts: a start that fails leaves nothing running
   where the next start would serve. *)

open Xynolog_conformance
open Expect

(* [wait], one of a process's waits on a check, given a check that raises:
   it fails with what the check raised, and the process is stopped. *)
let stopped_when_its_check_raises wait () =
  let sleeper =
    Process.spawn "sleeper" [ "sleep"; "60" ] (Process.run_environment ())
  in
  Fun.protect ~finally:(fun () -> Process.crash sleeper) @@ fun () ->
  fails "a wait whose check raises" "the check raised" (fun () ->
      wait sleeper (fun () -> failwith "the check raised"));
  check "the process is stopped" (not (Process.running sleeper))

let tests =
  [
    Testo.create ~category:[ "process" ]
      "stops a process whose readiness check raises, and fails with what it \
       raised"
      (stopped_when_its_check_raises (fun t ready ->
           Process.until_ready t ~timeout:5.0 "serve" ready));
    Testo.create ~category:[ "process" ]
      "stops a process whose check for serving raises, and fails with what it \
       raised"
      (stopped_when_its_check_raises (fun t serving ->
           Process.refused t ~timeout:5.0 serving));
  ]
