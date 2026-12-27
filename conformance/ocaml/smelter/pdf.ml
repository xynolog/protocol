(* What a Smelter does with a resource whose text is derived, as a PDF's is
   (SMELTER.md § The anchored text): it indexes the anchored text the resource
   has, whoever added it, each time the resource is given another; it says what
   it decided of one with words in it, and of one that says the document was
   declined (§ What it decides); it decides nothing, and leaves the points there
   are, while there is no text of the bytes the resource has, though a text of
   earlier ones is added; it indexes the text of bytes that come back; each point says which text it was cut from, and
   has the payload table's mark where that text was read from pixels; and it adds
   no text itself.

   No Smelter makes a PDF's text, so each one here is given by the case, as a
   person gives one. No text says what the page of its PDF draws, so a point
   that has a word of the page is one a Smelter made by reading the PDF. *)

open Xynolog_conformance
open Support

(* A PDF of one page, which draws a line that no text of a case has: its
   resource, and the checksum of its bytes. *)
let recorded_pdf (w : W.t) =
  let bytes = Pdf.of_pages [ [ "What the page itself draws" ] ] in
  (W.created w bytes pdf, Archivist_world.sha256 bytes)

(* Give a resource whose bytes have [checksum] the anchored text that says
   [words], and hold the Smelter to index it: it is settled as indexed under that
   checksum, and its one point is of those words, says that it was cut from that
   text, and is marked as read from pixels where the text was read by OCR. *)
let indexes ?method_ (w : W.t) id checksum words =
  let text, decided =
    given_text w id (Page_anchored_text.saying ?method_ words)
  in
  Check.equal "the decision" (decision id checksum "indexed") decided;
  Check.equal "its points' text, and what each was cut from"
    (`List [ `List [ str words; str text ] ])
    (cut_from w id);
  let machine_read, mark = Qdrant.payload_mark "resources" "machineRead" in
  Check.equal "whether each point is marked as read from pixels"
    (`List [ `Bool (method_ = Some "ocr") ])
    (`List
       (List.map
          (fun point ->
            `Bool (Protocol.at (payload point) [ machine_read ] = Some mark))
          (resource_points w id)))

(* Give a resource the anchored text that says its document was declined for
   [reason], and hold the Smelter to skip it for that, with no point left. *)
let skips (w : W.t) id checksum reason =
  let _, decided = given_text w id (Page_anchored_text.declining reason) in
  Check.equal "the decision" (decision ~reason id checksum "skipped") decided;
  Check.equal "its points" (`List []) (`List (resource_points w id))

(* Hold the Smelter, once it has applied [count] events, to have signalled no
   more than [decided] decisions of a resource. *)
let nothing_more (w : W.t) ~count ~decided id =
  ignore (W.applied w count : Yojson.Safe.t);
  W.unsettled w ~nth:(decided + 1) ~within:1.0 id

let no_text_yet (w : W.t) =
  let before = W.events_processed (W.health w) in
  let id, checksum = recorded_pdf w in
  nothing_more w ~count:(before + 1) ~decided:0 id;
  Check.equal "its points" (`List []) (`List (resource_points w id));
  Check.equal "how many anchored texts it was given" (`Int 0)
    (`Int (List.length (W.anchored_texts_added w id)));
  indexes w id checksum "What somebody read on the page a while later."

let its_text (w : W.t) =
  let id, checksum = recorded_pdf w in
  indexes w id checksum "What a person read on the page, and typed out.";
  Check.equal "how many anchored texts it was given" (`Int 1)
    (`Int (List.length (W.anchored_texts_added w id)))

let read_from_pixels (w : W.t) =
  let id, checksum = recorded_pdf w in
  indexes ~method_:"ocr" w id checksum "What an engine read in the pixels."

(* Each reason a document is declined for, as the protocol names them. *)
let every_decline (w : W.t) =
  List.iter
    (fun reason ->
      let id, checksum = recorded_pdf w in
      skips w id checksum (Yojson.Safe.Util.to_string reason))
    (Check.list
       (Protocol.component_json Gateway "ExtractionDeclinedReason")
       [ "enum" ])

let another_text (w : W.t) =
  let id, checksum = recorded_pdf w in
  indexes ~method_:"ocr" w id checksum "What an engine made out of the page.";
  indexes w id checksum "What a person made out of the page.";
  indexes w id checksum "What they made out of the page, put right once more."

let text_of_a_declined (w : W.t) =
  let id, checksum = recorded_pdf w in
  skips w id checksum "no-text-layer";
  indexes w id checksum "What a person saw on a page no engine could read."

let another_declines (w : W.t) =
  let id, checksum = recorded_pdf w in
  indexes w id checksum "A text that somebody then says is none.";
  skips w id checksum "no-text-layer"

let new_bytes (w : W.t) =
  let before = W.events_processed (W.health w) in
  let id, checksum = recorded_pdf w in
  indexes w id checksum "What was read from the bytes it had.";
  let points = resource_points w id in
  let changed =
    W.updated w id (Pdf.of_pages [ [ "What another page draws" ] ])
  in
  (* The PDF, its text, and its new bytes. *)
  nothing_more w ~count:(before + 3) ~decided:1 id;
  Check.equal "its points, before there is a text of the new bytes"
    (`List points)
    (`List (resource_points w id));
  indexes w id changed "What was read from the bytes it has now."

let page line = Pdf.of_pages [ [ line ] ]

let late_text (w : W.t) =
  let before = W.events_processed (W.health w) in
  let id, checksum = recorded_pdf w in
  indexes w id checksum "What was read from the first bytes.";
  let points = resource_points w id in
  let second = W.updated w id (page "What the second page draws") in
  let third = W.updated w id (page "What the third page draws") in
  ignore
    (W.read_late_by_hand w id ~read_from:second
       (Page_anchored_text.saying "What was read, too late, from the second.")
      : string);
  (* The PDF, its text, its new bytes twice, and the late text. *)
  nothing_more w ~count:(before + 5) ~decided:1 id;
  Check.equal "its points, once a text of earlier bytes is added" (`List points)
    (`List (resource_points w id));
  indexes w id third "What was read from the third bytes."

let bytes_back (w : W.t) =
  let first = page "What the first page draws" in
  let id = W.created w first pdf in
  let checksum = Archivist_world.sha256 first in
  let words = "What was read from the bytes that come back." in
  indexes w id checksum words;
  let changed = W.updated w id (page "What is drawn for a while") in
  indexes w id changed "What was read from the bytes it had for a while.";
  let back = W.updated w id first in
  Check.equal "the bytes that came back" (str checksum) (str back);
  Check.equal "the decision of the bytes that came back"
    (decision id checksum "indexed")
    (W.settled w ~nth:3 id);
  Check.equal "its points' text, and what each was cut from"
    (`List
       [
         `List
           [
             str words;
             str (Archivist_world.sha256 (Page_anchored_text.saying words));
           ];
       ])
    (cut_from w id);
  Check.equal "how many anchored texts it was given" (`Int 2)
    (`Int (List.length (W.anchored_texts_added w id)))

let tests implementations =
  in_world implementations "pdf"
    ~category:[ "a Smelter, and a resource whose text is derived" ]
    [
      Case.case
        "decides nothing of a PDF that has no anchored text, and adds none: it \
         signals nothing and makes no point until somebody gives it one"
        no_text_yet;
      Case.case
        "indexes a PDF from the anchored text somebody gave it: it is settled \
         as indexed under the checksum of its bytes, its point has the text's \
         words and says which text it was cut from, and it has no other text"
        its_text;
      Case.case "marks what it makes of a text that was read by OCR"
        read_from_pixels;
      Case.case
        "skips a PDF whose anchored text says it was declined, for the reason \
         that text states, whichever it is"
        every_decline;
      Case.case
        "indexes the anchored text a PDF is given in place of the one it had, \
         each time it is given one"
        another_text;
      Case.case
        "indexes a PDF that was declined from the text somebody writes out for \
         it"
        text_of_a_declined;
      Case.case
        "takes a PDF's points out when it is given an anchored text that says \
         it was declined"
        another_declines;
      Case.case
        "keeps the points of a PDF that is given new bytes, and signals \
         nothing, until somebody gives it a text read from them, which it then \
         indexes in their place"
        new_bytes;
      Case.case
        "keeps the points of a PDF whose bytes changed, and signals nothing, \
         when somebody adds a text read from bytes it had before"
        late_text;
      Case.case
        "indexes a PDF whose earlier bytes come back from the text those bytes \
         have, though nobody adds one"
        bytes_back;
    ]
