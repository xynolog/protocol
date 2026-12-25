(* What a Smelter does with a PDF (SMELTER.md § A PDF's text,
   § The anchored text): the text it derives, with where each word is on a
   page, which it adds to the resource before it says anything of it; that it
   indexes the text the resource has, whoever added it, and derives none beside
   one; and what it signals of a PDF it has decided on, one it indexed and one
   it declined (§ What it decides). And that it reads a scan by OCR: the one
   document here that is a file, the scan the extraction table holds beside its
   cases (heldBeside.legibleScan), of which a case holds what the table's rule
   says of a scan, and looks for no word, and that every point made from it
   carries the payload table's mark of text read from pixels.

   What each kind of PDF becomes is
   definitions/tables/smelter/extraction_cases.ml, which every implementation
   runs through its own reader. The documents here are a few lines of ASCII
   (harness/pdf.ml), and a case looks for whole words of them: never for a
   page's text as a whole, nor for where a space falls between two words, in
   which readers differ. *)

open Xynolog_conformance
open Support

let sha256 = Archivist_world.sha256
let to_string = Yojson.Safe.Util.to_string

module Extraction = Xynolog_protocol.Tables.Smelter_extraction_cases

(* Record bytes as a PDF, and wait for what the Smelter decides of them: its
   id, the checksum of its bytes, and the decision. *)
let recorded_pdf (w : W.t) bytes =
  let id = W.created w bytes pdf in
  (id, sha256 bytes, W.settled w id)

(* The one anchored text the Smelter has added to a resource, as its event. *)
let the_one_added (w : W.t) id =
  match W.anchored_texts_added w id with
  | [ event ] ->
      Check.equal "who added it"
        (str (W.smelter_did w))
        (Check.at event [ "userId" ]);
      event
  | events ->
      failwith
        (Printf.sprintf "%d anchored texts were added to %s, and not one"
           (List.length events) id)

(* What the anchored text the Smelter added to a resource, read from bytes of
   [checksum], unpacks to: the one it has, as any reader reads it. *)
let derived (w : W.t) id checksum =
  let added = Check.at (the_one_added w id) [ "payload"; "representation" ] in
  Check.equal "what it says it was read from" (str checksum)
    (Check.at added [ "contentChecksum" ]);
  Check.equal "the one the resource has"
    (Check.at added [ "checksum" ])
    (match Archivist_world.anchored_text_checksum w.kb id with
    | Some checksum -> str checksum
    | None -> `Null);
  Archivist_world.extracted w.kb id

let resource_points (w : W.t) id = Qdrant.points_of w.index "resources" id

(* The text of a resource's points, one chunk after another. *)
let indexed_text (w : W.t) id =
  String.concat "\n" (List.map payload_text (resource_points w id))

let contains what text word =
  Check.that (Printf.sprintf "%s holds %s" what word) (mentions word text)

(* Hold every point of a resource to say that it was cut from the anchored text
   the resource has, and there to be one. *)
let cut_from_its_text (w : W.t) id =
  let named = Qdrant.optional_member "resources" "anchoredTextChecksum" in
  let points = resource_points w id in
  Check.that "it has points" (points <> []);
  List.iter
    (fun point ->
      Check.equal
        ("the anchored text the point says it was cut from: "
       ^ Check.shown point)
        (match Archivist_world.anchored_text_checksum w.kb id with
        | Some checksum -> str checksum
        | None -> `Null)
        (Check.at (payload point) [ named ]))
    points

(* Whether each point of a resource is marked as text read from pixels. *)
let marked (w : W.t) id =
  let machine_read, mark = Qdrant.payload_mark "resources" "machineRead" in
  List.map
    (fun point -> Protocol.at (payload point) [ machine_read ] = Some mark)
    (resource_points w id)

let read_from_its_text (w : W.t) =
  let id, checksum, decided =
    recorded_pdf w
      (Pdf.of_pages
         [ [ "A heron waits in the reedbed"; "while a kingfisher dives" ] ])
  in
  Check.equal "the decision" (decision id checksum "indexed") decided;
  (* indexed is signalled once the points are written. *)
  let text = indexed_text w id in
  List.iter
    (contains "its points' text" text)
    [ "heron"; "reedbed"; "kingfisher" ];
  cut_from_its_text w id;
  Check.that "no point is marked as read from pixels"
    (not (List.mem true (marked w id)))

(* The bytes of the scan definitions/tables/smelter/extraction_cases.ml holds
   beside its cases, from the file it names in its directory of fixtures. The
   suite runs from the root of the repository, which the directory is given
   from. *)
let legible_scan () =
  let ({ fixtures; held_beside; _ } : Extraction.t) =
    (Protocol.tables ()).smelter_extraction_cases
  in
  let ({ legible_scan = file; _ } : Extraction.held_beside) = held_beside in
  In_channel.with_open_bin (Filename.concat fixtures file) In_channel.input_all

(* Bytes recorded as a PDF that the Smelter declines for [reason]: it is
   skipped, has no points, and its anchored text says it was declined. *)
let declined_as reason bytes (w : W.t) =
  let id, checksum, decided = recorded_pdf w bytes in
  Check.equal "the decision" (decision ~reason id checksum "skipped") decided;
  Check.equal "its points" (`List []) (`List (resource_points w id));
  Check.equal "its anchored text"
    (`Assoc [ ("kind", str "declined"); ("declined", str reason) ])
    (derived w id checksum)

(* Give a resource the anchored text that says [words], as a person, and wait
   until the Smelter has decided on it, its [nth] decision of the resource:
   the points are then of those words alone. *)
let corrected (w : W.t) ~nth id checksum words =
  ignore (W.read_by_hand w id (Page_anchored_text.saying words) : string);
  Check.equal "the decision on the text somebody added"
    (decision id checksum "indexed")
    (W.settled w ~nth id);
  Check.equal "its points' text" (str words) (str (indexed_text w id));
  cut_from_its_text w id;
  Check.that "no point is marked as read from pixels"
    (not (List.mem true (marked w id)))

(* The Smelter's own text of a resource is the first the resource had, and it
   has added none since. *)
let derived_once (w : W.t) id =
  Check.equal "how many the Smelter added" (`Int 1)
    (`Int
       (List.length
          (List.filter
             (fun event ->
               Protocol.at event [ "userId" ] = Some (str (W.smelter_did w)))
             (W.anchored_texts_added w id))))

let anothers_text (w : W.t) =
  let id, checksum, _ = recorded_pdf w (legible_scan ()) in
  Check.that "every point is marked as read from pixels"
    (not (List.mem false (marked w id)));
  corrected w ~nth:2 id checksum
    "What a person read on the page, and typed out.";
  corrected w ~nth:3 id checksum "What they typed out, put right once more.";
  derived_once w id

let text_of_a_declined (w : W.t) =
  let id, checksum, decided = recorded_pdf w (Pdf.of_pages [ [] ]) in
  Check.like "the decision" (`Assoc [ ("outcome", str "skipped") ]) decided;
  corrected w ~nth:2 id checksum
    "What a person saw on a page no engine could read.";
  derived_once w id

let another_declines (w : W.t) =
  let id, checksum, _ =
    recorded_pdf w (Pdf.of_pages [ [ "A plover feigns a broken wing" ] ])
  in
  ignore
    (W.read_by_hand w id (Page_anchored_text.declining "no-text-layer")
      : string);
  Check.equal "the decision"
    (decision ~reason:"no-text-layer" id checksum "skipped")
    (W.settled w ~nth:2 id);
  Check.equal "its points" (`List []) (`List (resource_points w id))

let its_own_event (w : W.t) =
  let before = W.events_processed (W.health w) in
  let id, _, _ =
    recorded_pdf w (Pdf.of_pages [ [ "A dipper walks under the weir" ] ])
  in
  (* The resource, and the text that was added to it: once both are applied,
     the text's event has had whatever work it asks for. *)
  ignore (W.applied w (before + 2) : Yojson.Safe.t);
  W.unsettled w ~nth:2 ~within:1.0 id;
  derived_once w id

let bytes_changed (w : W.t) =
  let id, _, _ =
    recorded_pdf w (Pdf.of_pages [ [ "A siskin feeds in the alder" ] ])
  in
  let first = Archivist_world.anchored_text_checksum w.kb id in
  let checksum =
    W.updated w id (Pdf.of_pages [ [ "A redpoll feeds in the birch" ] ])
  in
  Check.equal "the decision on the new bytes"
    (decision id checksum "indexed")
    (W.settled w ~nth:2 id);
  (* One anchored text, and not the first: it was read from the new bytes, and
     took the first one's place. *)
  Check.that "it has another anchored text"
    (Archivist_world.anchored_text_checksum w.kb id <> first);
  let outcome = Archivist_world.extracted w.kb id in
  contains "the text" (to_string (Check.at outcome [ "text" ])) "redpoll";
  Check.equal "what each it added was read from"
    (strs
       [ sha256 (Pdf.of_pages [ [ "A siskin feeds in the alder" ] ]); checksum ])
    (`List
       (List.map
          (fun event ->
            Check.at event [ "payload"; "representation"; "contentChecksum" ])
          (W.anchored_texts_added w id)));
  Check.that "no point is of the old text"
    (not (mentions "siskin" (indexed_text w id)));
  cut_from_its_text w id

let none_for_a_text (w : W.t) =
  let id = W.created w "A curlew calls over the moor, in plain text.\n" plain in
  Check.like "the decision"
    (`Assoc [ ("outcome", str "indexed") ])
    (W.settled w id);
  let image = W.created w png "image/png" in
  Check.like "the picture's decision"
    (`Assoc [ ("outcome", str "skipped") ])
    (W.settled w image);
  Check.equal "how many anchored texts were added to either" (`Int 0)
    (`Int
       (List.length (List.concat_map (W.anchored_texts_added w) [ id; image ])))

let tests implementations =
  in_world implementations "pdf"
    ~category:[ "a Smelter, given a PDF" ]
    [
      Case.case
        "reads a PDF with text of its own from that text: it is settled as \
         indexed under the checksum of its bytes, its points have the words \
         drawn and say which anchored text they were cut from, and none is \
         marked as read from pixels"
        read_from_its_text;
      Case.case
        "declines a PDF whose pages draw nothing as having no text layer: it \
         is skipped, has no points, and its anchored text says so"
        (declined_as "no-text-layer" (Pdf.of_pages [ []; [] ]));
      Case.case
        "declines bytes that are no PDF, recorded as one, as corrupt: it is \
         skipped, has no points, and its anchored text says so"
        (declined_as "corrupt" not_a_pdf);
      Case.case
        "indexes the anchored text somebody adds to a PDF in place of the one \
         it derived, each time they add one, and derives none again"
        anothers_text;
      Case.case
        "indexes a PDF it had declined from the text somebody writes out for it"
        text_of_a_declined;
      Case.case
        "takes a PDF's points out when somebody's anchored text says that it \
         was declined"
        another_declines;
      Case.case
        "decides nothing again when the event of a text it added itself arrives"
        its_own_event;
      Case.case
        "derives a PDF's text again from new bytes, and adds it in place of \
         the one read from the bytes it had"
        bytes_changed;
      Case.case
        "adds no anchored text to a resource whose text is its bytes, or that \
         has none"
        none_for_a_text;
    ]
