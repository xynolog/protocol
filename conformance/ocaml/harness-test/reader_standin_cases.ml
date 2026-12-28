(* The reader a stranger's file has taken over, or has broken. Where nothing is
   kept from it, it gets at everything it tries, and says so; where nothing
   stops it, it takes and answers all it is to, and says that. A case that finds
   it kept from something, or stopped, then finds that of the service. *)

open Xynolog_conformance
open Expect

let is what expected found =
  check
    (Printf.sprintf "%s: %s, and not %s" what (String.concat " " found)
       (String.concat " " expected))
    (expected = found)

let by_the_network = [ "a connection"; "a datagram" ]
let tries bystander = Reader_standin.Tries bystander

let kept_from_nothing () =
  Reader_standin.with_one tries @@ fun around ->
  is "what it gets at" Reader_standin.got_by_a_case (around.gets_at ());
  is "what reached the case" by_the_network (around.arrived ())

let started ?(variables = []) asked =
  Process.spawn "reader"
    (Filename.concat Reader_standin.directory Reader_standin.program :: asked)
    variables

(* An image, asked for with [options] too. *)
let an_image_with options =
  [ "stdin"; "stdout"; "--psm"; "3"; "-l"; "eng" ] @ options @ [ "tsv" ]

let an_image = an_image_with []

(* What it says, asked so, once it has ended well. *)
let ran ?variables asked =
  let reader = started ?variables asked in
  let code = Eio.Promise.await reader.exited in
  Eio.Promise.await reader.drained;
  check
    ("it reads: " ^ String.concat "\n" (Process.output reader))
    (code = Some 0);
  String.concat "\n" (Process.output reader)

(* Started as a service starts [tesseract], but with [variables], and nothing
   else kept from it, it says [got]. A system may keep a process's memory from
   all but the ones that started it (Linux's Yama), so what it says of that is
   not held here. *)
let with_variables variables got () =
  Reader_standin.with_one tries @@ fun around ->
  is "its version" [ "tesseract 5.5.1" ] [ ran [ "--version" ] ];
  let but_memory =
    List.filter (fun word -> not (String.starts_with ~prefix:"Memory" word))
  in
  is "what it says it got" (but_memory got)
    (but_memory (Reader_standin.said_in (ran ~variables an_image)));
  is "what reached the case" by_the_network (around.arrived ())

let turns_to_another_way () =
  Reader_standin.with_one (fun _ -> Reads_nothing) @@ fun around ->
  around.turns_to (Answers_on 1);
  let said = ran an_image in
  check "it does what it was last told to"
    (Re.execp (Re.compile (Re.str Reader_standin.said_it_all)) said)

(* It ends as one that is broken does, or goes on, as [held] says, which leaves
   [left] processes: one is of its own starting. What is left is gone with the
   case. *)
let leaves does held left () =
  Reader_standin.with_one
    (fun _ -> does)
    (fun _ ->
      held (started an_image);
      is "how many processes are left"
        [ string_of_int left ]
        [ string_of_int (List.length (Reader_standin.running ())) ]);
  Run.eventually "what it left to be gone" 5.0 (fun () ->
      if Reader_standin.running () = [] then Some () else None)

let breaks (reader : Process.t) =
  check "a signal ended it" (Eio.Promise.await reader.exited = None)

let goes_on (reader : Process.t) =
  Run.sleep 1.0;
  check "it still runs" (Process.running reader)

(* Little enough for any machine. *)
let takes_it_all does said () =
  Reader_standin.with_one (fun _ -> does) @@ fun _ ->
  check ("it says " ^ said) (Re.execp (Re.compile (Re.str said)) (ran an_image))

(* What it read is the last thing it says: as [last] of the table, or as a text
   after it. *)
let ends_with last options () =
  Reader_standin.with_one (fun _ -> Takes_memory 1) @@ fun _ ->
  let lines = String.split_on_char '\n' (ran (an_image_with options)) in
  is "its last line" [ last ] [ List.nth lines (List.length lines - 1) ]

let a_row = "5\t1\t1\t1\t1\t1\t0\t0\t9\t10\t96\t" ^ Reader_standin.took_it_all

let tests =
  [
    Testo.create ~category:[ "a reader taken over" ]
      "gets at everything it tries, where nothing is kept from it"
      kept_from_nothing;
    Testo.create ~category:[ "a reader taken over" ]
      "gets at all but the variables, where it is only started with none of \
       the service's"
      (with_variables
         [ ("PATH", "/usr/bin:/bin") ]
         Reader_standin.got_by_a_case);
    Testo.create ~category:[ "a reader taken over" ]
      "gets at a key it is started with"
      (with_variables
         [ (Reader_standin.key, "a key that opens nothing") ]
         Reader_standin.got_at_all);
    Testo.create ~category:[ "a reader taken over" ]
      "gets at the PATH of a service that starts it with its own"
      (with_variables
         [ ("PATH", Reader_standin.directory ^ ":/usr/bin") ]
         Reader_standin.got_at_all);
    Testo.create ~category:[ "a reader taken over" ]
      "does what a case turns it to" turns_to_another_way;
    Testo.create ~category:[ "a reader taken over" ]
      "breaks, and leaves a process of its own behind" (leaves Crashes breaks 1);
    Testo.create ~category:[ "a reader taken over" ]
      "goes on without end, and leaves a process of its own behind"
      (leaves Never_ends goes_on 2);
    Testo.create ~category:[ "a reader taken over" ]
      "takes all the memory it is to, where nothing stops it, and says so"
      (takes_it_all (Takes_memory 256) Reader_standin.took_it_all);
    Testo.create ~category:[ "a reader taken over" ]
      "answers all it is to, where nothing stops it, and says so"
      (takes_it_all (Answers_on 1) Reader_standin.said_it_all);
    Testo.create ~category:[ "a reader taken over" ]
      "says what it read as a table alone, where no text is asked for"
      (ends_with a_row []);
    Testo.create ~category:[ "a reader taken over" ]
      "says it as a text after the table, where a variable asks for one"
      (ends_with Reader_standin.took_it_all [ "-c"; "tessedit_create_txt=1" ]);
    Testo.create ~category:[ "a reader taken over" ]
      "says it as a text after the table, where a configuration asks for one"
      (ends_with Reader_standin.took_it_all [ "txt" ]);
  ]
