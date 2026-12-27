(* The reader a stranger's file has taken over: where nothing is kept from it,
   it gets at everything it tries, and says so. A case of a service's that
   finds it kept from all of it then finds that of the service. *)

open Xynolog_conformance
open Expect

let is what expected found =
  check
    (Printf.sprintf "%s: %s, and not %s" what (String.concat " " found)
       (String.concat " " expected))
    (expected = found)

let by_the_network = [ "a connection"; "a datagram" ]

let kept_from_nothing () =
  Reader_standin.with_one @@ fun arrived ->
  is "what it gets at" (Reader_standin.all_said true) (Reader_standin.tried ());
  is "what reached the case" by_the_network (arrived ())

(* Started as a service starts [tesseract], with no variable and nothing else
   kept from it. A system may keep a process's memory from all but the ones
   that started it (Linux's Yama), so what it says of that is not held here. *)
let with_no_variable () =
  Reader_standin.with_one @@ fun arrived ->
  let ran asked =
    let reader =
      Process.spawn "reader"
        (Filename.concat Reader_standin.directory Reader_standin.program
        :: asked)
        []
    in
    let code = Eio.Promise.await reader.exited in
    Eio.Promise.await reader.drained;
    check
      ("it reads: " ^ String.concat "\n" (Process.output reader))
      (code = Some 0);
    String.concat "\n" (Process.output reader)
  in
  is "its version" [ "tesseract 5.5.1" ] [ ran [ "--version" ] ];
  let read = ran [ "stdin"; "stdout"; "--psm"; "3"; "-l"; "eng"; "tsv" ] in
  let but_memory =
    List.filter (fun word -> not (String.starts_with ~prefix:"Memory" word))
  in
  is "what it says it got"
    ("VariableKept" :: List.tl (but_memory (Reader_standin.all_said true)))
    (but_memory (Reader_standin.said_in read));
  is "what reached the case" by_the_network (arrived ())

let tests =
  [
    Testo.create ~category:[ "a reader taken over" ]
      "gets at everything it tries, where nothing is kept from it"
      kept_from_nothing;
    Testo.create ~category:[ "a reader taken over" ]
      "gets at all but the variables, where it is only started with none"
      with_no_variable;
  ]
