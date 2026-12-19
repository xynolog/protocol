(* The processes a suite starts: a start that fails leaves nothing running
   where the next start would serve, and says what the others wrote. *)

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

(* A start that fails says what each other process still running wrote: what
   it was waiting on may be one of them. *)
let a_failed_start_shows_the_others () =
  let spawn name script =
    Process.spawn name [ "sh"; "-c"; script ] (Process.run_environment ())
  in
  let other = spawn "neighbour" "echo heard nothing; exec sleep 60" in
  Fun.protect ~finally:(fun () -> Process.crash other) @@ fun () ->
  Run.eventually "the neighbour to write" 5.0 (fun () ->
      if Process.output other = [] then None else Some ());
  fails "a start that exits"
    "code 3(.|\n)*the neighbour, still running(.|\n)*heard nothing" (fun () ->
      let starting = spawn "starter" "exit 3" in
      Process.until_ready starting ~timeout:5.0 "serve" (fun () -> false))

let tests =
  [
    Testo.create ~category:[ "process" ]
      "a start that fails says what each other running process last wrote"
      a_failed_start_shows_the_others;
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
