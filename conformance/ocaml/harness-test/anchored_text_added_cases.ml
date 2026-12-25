(* What the stand-in Archivist makes of an anchored text it is sent, held to
   the rules of ARCHIVIST.md § The HTTP surface. *)

open Xynolog_conformance
open Expect
module Standin = Archivist_standin

let pdf = (Standin.display "file://paper.pdf" "application/pdf", "the paper")
let read = Page_anchored_text.saying "a fox"
let corrected = Page_anchored_text.saying "a fax"

let stated ?replaces ?language ?instrument content =
  Page_anchored_text.stated
    ?replaces:(Option.map Standin.sha256 replaces)
    ?language ?instrument (Standin.sha256 content)

(* Adding [file], stated as [fields] say, to a resource of [display] whose
   anchored text is [held]. *)
let adding ?(display = Some pdf) ?held ?(by = "did:web:a:users:ada") fields file
    =
  Standin.text_added ~display ~held ~by "res-1" fields file

let there fields file =
  match adding fields file with
  | Ok (stored, true) -> (stored, file)
  | _ -> failwith "it was not added"

let is_added () =
  let first = there (stated "the paper") read in
  check "one added where the resource has none says what it was read from"
    ((fst first).read_from = Some (Standin.sha256 "the paper"));
  match adding ~held:first (stated ~replaces:read "the paper") corrected with
  | Ok (stored, true) ->
      check "one that names it takes its place"
        (stored.storage_uri = (fst first).storage_uri)
  | _ -> failwith "one that names the one there was not added"

let is_there_already () =
  let fields = stated ~language:"en" "the paper" in
  let held = there fields read in
  let again ?by fields = adding ~held ?by fields read in
  check "the same one, sent again" (again fields = Ok (fst held, false));
  List.iter
    (fun (what, sent) ->
      check what
        (sent
        = Error
            ( "representation-text-replaced",
              [ ("checksum", Standin.sha256 read) ] )))
    [
      ("the same bytes from another", again ~by:"did:web:a:users:bea" fields);
      ("the same bytes in another language", again (stated "the paper"));
      ( "the same bytes made with something",
        again
          (stated ~language:"en" ~instrument:Instruments.allowed "the paper") );
    ]

let is_refused () =
  let held = there (stated "the paper") read in
  let markdown = (Standin.display "file://a.md" "text/markdown", "# a") in
  List.iter
    (fun (what, sent, name, fill) -> check what (sent = Error (name, fill)))
    [
      ( "read from other content than the display is",
        adding (stated "another paper") read,
        "representation-text-of-other-content",
        [] );
      ( "for a display whose text is its bytes",
        adding ~display:(Some markdown) (stated "# a") read,
        "representation-text-not-derived",
        [ ("type", "text/markdown") ] );
      ( "for a resource that is not there",
        adding ~display:None (stated "the paper") read,
        "representation-no-resource",
        [] );
      ( "one that names none where there is one",
        adding ~held (stated "the paper") corrected,
        "representation-text-replaced",
        [ ("checksum", Standin.sha256 read) ] );
      ( "one that names another than is there",
        adding ~held (stated ~replaces:corrected "the paper") corrected,
        "representation-text-replaced",
        [ ("checksum", Standin.sha256 read) ] );
      ( "one that names one where there is none",
        adding (stated ~replaces:read "the paper") corrected,
        "representation-text-replaced",
        [ ("checksum", "none") ] );
    ];
  match adding (stated "the paper") "a fox" with
  | Error ("representation-not-an-anchored-text", _) -> ()
  | _ -> failwith "bytes that do not unpack were not refused"

let states_its_fields () =
  let refusals = Standin.addition_refusals in
  let fields = stated "the paper" in
  check "an anchored text's own" (refusals fields (Some read) = []);
  check "one with no file" (refusals fields None <> []);
  check "one that names its place"
    (refusals (("storageUri", "file://a.json") :: fields) (Some read) <> []);
  List.iter
    (fun (missing, fields) ->
      refused ("without " ^ missing) missing
        (Error
           (String.concat "; "
              (refusals (List.remove_assoc missing fields) (Some read)))))
    [
      ("contentChecksum", fields);
      ( "storageUri",
        [
          ("format", "text/plain");
          ("rel", "source");
          ("storageUri", "file://a.txt");
        ] );
    ]

let tests =
  List.map
    (fun (name, case) ->
      Testo.create
        ~category:[ "an anchored text sent to the stand-in" ]
        name case)
    [
      ("is the resource's, in place of the one it names", is_added);
      ("is told from the one the resource has already", is_there_already);
      ("is refused as the Archivist refuses it", is_refused);
      ("states the fields its role is given", states_its_fields);
    ]
