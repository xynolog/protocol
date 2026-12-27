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

(* Adding [file], stated as [fields] say, to a resource of [display] whose log
   says it had the contents [had], and which was given [texts]. *)
let adding ?(display = Some pdf) ?(had = []) ?(texts = [])
    ?(by = "did:web:a:users:ada") fields file =
  Standin.text_added ~display
    ~had:(List.map Standin.sha256 had)
    ~texts ~by "res-1" fields file

let there fields file =
  match adding fields file with
  | Ok (stored, true) -> (stored, file)
  | _ -> failwith "it was not added"

let is_added () =
  let first = there (stated "the paper") read in
  check "one added where the resource has none says what it was read from"
    ((fst first).read_from = Some (Standin.sha256 "the paper"));
  match
    adding ~texts:[ first ] (stated ~replaces:read "the paper") corrected
  with
  | Ok (stored, true) ->
      check "one that names it takes its place"
        (stored.storage_uri = (fst first).storage_uri)
  | _ -> failwith "one that names the one there was not added"

let is_there_already () =
  let fields = stated ~language:"en" "the paper" in
  let held = there fields read in
  let again ?by fields = adding ~texts:[ held ] ?by fields read in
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

(* A text of what the display was is that content's, and no other's: it takes
   the place of none but its own. *)
let of_an_earlier_content () =
  let had = [ "the draft" ] in
  let present = there (stated "the paper") read in
  match adding ~had ~texts:[ present ] (stated "the draft") corrected with
  | Ok (late, true) ->
      check "it says what it was read from"
        (late.read_from = Some (Standin.sha256 "the draft"));
      check "it is at a place of its own"
        (late.storage_uri <> (fst present).storage_uri);
      let texts = [ present; (late, corrected) ] in
      check "it is told when it is sent again"
        (adding ~had ~texts (stated "the draft") corrected = Ok (late, false));
      check "one that names the present content's is refused"
        (adding ~had ~texts (stated ~replaces:read "the draft") read
        = Error
            ( "representation-text-replaced",
              [ ("checksum", Standin.sha256 corrected) ] ));
      check "one that names its own content's takes its place"
        (match
           adding ~had ~texts (stated ~replaces:corrected "the draft") read
         with
        | Ok (again, true) -> again.storage_uri = late.storage_uri
        | _ -> false)
  | _ -> failwith "a text of what the display was is not added"

let is_shown () =
  let shows = Standin.shows ~display:(Some (Standin.sha256 "the paper")) in
  let read_from content =
    Standin.anchored_text "res-1" (Standin.sha256 content)
  in
  check "the present content's" (shows (read_from "the paper"));
  check "not an earlier content's" (not (shows (read_from "the draft")));
  check "none where there is no display"
    (not (Standin.shows ~display:None (read_from "the paper")));
  check "one a case gives with nothing said of its content"
    (shows
       (Standin.file_as ~rel:Page_anchored_text.rel "file://a.json"
          Page_anchored_text.media_type));
  check "any other file"
    (shows (Standin.file_as ~rel:"source" "file://a.md" "text/markdown"))

let contents_given () =
  let given ?(uploads = []) events =
    Standin.contents_given ~uploads ~events "res-1"
  in
  let uploaded resource_id file : Standin.upload =
    {
      fields = [];
      file;
      further = [];
      strays = [];
      principal = "did:web:a:users:ada";
      roles = None;
      key = "key";
      resource_id;
    }
  in
  let event type_ payload =
    `Assoc [ ("type", `String type_); ("payload", `Assoc payload) ]
  in
  let of_content type_ checksum =
    event type_ [ ("contentChecksum", `String checksum) ]
  in
  check "each content a log gives the display"
    (given
       [
         of_content "yield:created" "a";
         event "yield:representation-added"
           [ ("representation", `Assoc [ ("contentChecksum", `String "b") ]) ];
         of_content "yield:updated" "c";
         event "yield:representation-added"
           [
             ( "representation",
               `Assoc [ ("rel", `String "display"); ("checksum", `String "e") ]
             );
           ];
         event "mark:archived" [];
       ]
    = [ "a"; "c"; "e" ]);
  check "a copy's" (given [ of_content "yield:cloned" "d" ] = [ "d" ]);
  check "what it was uploaded with, and no other resource's"
    (given
       ~uploads:[ uploaded "res-1" "the paper"; uploaded "res-2" "another" ]
       [ of_content "yield:updated" "c" ]
    = [ Standin.sha256 "the paper"; "c" ])

let is_refused () =
  let texts = [ there (stated "the paper") read ] in
  let markdown = (Standin.display "file://a.md" "text/markdown", "# a") in
  List.iter
    (fun (what, sent, name, fill) -> check what (sent = Error (name, fill)))
    [
      ( "read from content the display never had",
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
        adding ~texts (stated "the paper") corrected,
        "representation-text-replaced",
        [ ("checksum", Standin.sha256 read) ] );
      ( "one that names another than is there",
        adding ~texts (stated ~replaces:corrected "the paper") corrected,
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
      ("of what the display was is that content's", of_an_earlier_content);
      ("is of a content the display was given", contents_given);
      ("is shown where it is the present content's", is_shown);
      ("is refused as the Archivist refuses it", is_refused);
      ("states the fields its role is given", states_its_fields);
    ]
