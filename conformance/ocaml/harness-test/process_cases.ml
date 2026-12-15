(* The processes the harness starts. One whose wait fails is not left
   running: no one is handed it to stop, and the next process a suite starts
   on its port would find it there. *)

open Xynolog_conformance
open Expect

(* [case] on a process that runs until it is stopped and answers nothing,
   which is killed however the case ends. *)
let on_a_sleeper case () =
  let process =
    Process.spawn "sleeper" [ "sleep"; "600" ] (Process.run_environment ())
  in
  Fun.protect
    ~finally:(fun () -> Process.crash process)
    (fun () -> case process)

let ready_check_fails process =
  fails "the wait fails with what its check failed with" "no SleeperHealth"
    (fun () ->
      Process.until_ready process ~timeout:30.0 "serve" (fun () ->
          failwith "it answered what is no SleeperHealth"));
  check "the process is not running" (not (Process.running process))

let serving_check_fails process =
  fails "the wait fails with what its check failed with" "no HTTP reply"
    (fun () ->
      Process.refused process ~timeout:30.0 (fun () ->
          failwith "it wrote what is no HTTP reply"));
  check "the process is not running" (not (Process.running process))

let tests =
  List.map
    (fun (name, case) ->
      Testo.create
        ~category:[ "a process the harness starts" ]
        name (on_a_sleeper case))
    [
      ( "is killed when the check of whether it is ready fails",
        ready_check_fails );
      ( "is killed when the check of whether it serves, where it must refuse \
         to start, fails",
        serving_check_fails );
    ]
