(* What the stand-in Archivist reads of an upload's multipart form. *)

open Xynolog_conformance
open Expect

let field name value = (name, None, value)
let file name bytes = (name, Some (name ^ ".bin"), bytes)

let strays ~further parts =
  let _, _, _, strays = Archivist_standin.form_of ~further parts in
  strays

let as_its_route_takes_it () =
  let parts =
    [
      field "rel" "source";
      field "format" "text/plain";
      file "file" "one";
      file "representation" "two";
      file "representation" "three";
    ]
  in
  check "an upload with two further files"
    (Archivist_standin.form_of ~further:true parts
    = ( [ ("rel", "source"); ("format", "text/plain") ],
        Some "one",
        [ "two"; "three" ],
        [] ))

let otherwise () =
  List.iter
    (fun (what, further, parts, expected) ->
      let strays = strays ~further parts in
      check (what ^ ": " ^ String.concat ", " strays) (strays = expected))
    [
      ( "a field said twice",
        true,
        [ field "rel" "source"; field "rel" "other"; file "file" "one" ],
        [ "rel" ] );
      ("two files", true, [ file "file" "one"; file "file" "two" ], [ "file" ]);
      ( "a file no route takes",
        true,
        [ file "file" "one"; file "sketch" "two" ],
        [ "sketch" ] );
      ( "a further file where the route takes one file",
        false,
        [ file "file" "one"; file "representation" "two" ],
        [ "representation" ] );
    ]

let instruments () =
  let refusals text =
    Archivist_standin.instrument_refusals [ ("instrument", text) ]
  in
  check "a form that says nothing of one"
    (Archivist_standin.instrument_refusals [ ("rel", "source") ] = []);
  check "one that says all it may"
    (refusals (Yojson.Safe.to_string Instruments.allowed) = []);
  check "text that is not JSON" (refusals "a pen" = [ "instrument is not JSON" ]);
  check "an empty list" (refusals "[]" <> []);
  List.iter
    (fun (refused : Instruments.refused) ->
      check refused.why (refusals (Yojson.Safe.to_string refused.said) <> []))
    (Instruments.refused ())

let tests =
  List.map
    (fun (name, case) ->
      Testo.create ~category:[ "an upload's form" ] name case)
    [
      ("is read as its route takes it", as_its_route_takes_it);
      ("is read with what its route does not take", otherwise);
      ( "states an instrument its schema allows, or is refused for it",
        instruments );
    ]
