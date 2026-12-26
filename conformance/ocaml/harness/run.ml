(* The one Eio environment a harness program runs in, and the switch that
   holds what lives as long as the program: a world, its servers and its
   processes. [main] opens both; everything else reads them here. *)

let state : (Eio_unix.Stdenv.base * Eio.Switch.t) option ref = ref None

let current () =
  match !state with
  | Some current -> current
  | None -> failwith "the harness is asked for its environment outside Run.main"

let env () = fst (current ())
let sw () = snd (current ())
let net () = Eio.Stdenv.net (env ())
let process_mgr () = Eio.Stdenv.process_mgr (env ())

(* The time of day, for what a program under test tells by it. It is put right
   as it runs, by as much as half a second at once in a virtual machine, so how
   long something took is read of [steady]. *)
let now () = Eio.Time.now (Eio.Stdenv.clock (env ()))

(* The clock that is never set: every wait here ends by it, and [steady] is its
   seconds. *)
let mono_clock () = Eio.Stdenv.mono_clock (env ())
let sleep seconds = Eio.Time.Mono.sleep (mono_clock ()) seconds
let within seconds = Eio.Time.Timeout.seconds (mono_clock ()) seconds

let steady () =
  let at = Eio.Time.Mono.now (mono_clock ()) in
  Int64.to_float (Mtime.to_uint64_ns at) /. 1e9

let main program =
  Eio_main.run (fun env ->
      Eio.Switch.run (fun sw ->
          state := Some ((env :> Eio_unix.Stdenv.base), sw);
          program ()))

exception Timed_out of string

(* Poll [probe] until it answers, after each [every] seconds, or fail after
   [timeout] seconds naming [what]. *)
let eventually ?(every = 0.025) what timeout probe =
  let deadline = steady () +. timeout in
  let rec poll () =
    match probe () with
    | Some value -> value
    | None ->
        if steady () > deadline then
          raise
            (Timed_out
               (Printf.sprintf "timed out after %g s waiting for %s" timeout
                  what))
        else (
          sleep every;
          poll ())
  in
  poll ()

let () =
  Printexc.register_printer (function Timed_out what -> Some what | _ -> None)

(* Wait until [probe] answers, asked again each time [changed] is
   broadcast, or fail after [timeout] seconds naming [what]. *)
let until changed ?(timeout = 10.0) what probe =
  let deadline = steady () +. timeout in
  let rec wait () =
    match probe () with
    | Some value -> value
    | None ->
        let remaining = deadline -. steady () in
        if remaining <= 0.0 then
          raise
            (Timed_out
               (Printf.sprintf "timed out after %g s waiting for %s" timeout
                  what));
        ignore
          (Eio.Time.Timeout.run (within remaining) (fun () ->
               Ok (Eio.Condition.await_no_mutex changed)));
        wait ()
  in
  wait ()
