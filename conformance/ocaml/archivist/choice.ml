(* Which of a resource's representations a read of its bytes is given
   (TRANSPORT-HTTP.md § Which representation is answered): the one its `Accept`
   prefers, as definitions/tables/archivist/accept_cases.ml has it, of what the
   resource holds when it is read; or the one it names by its checksum. *)

open Xynolog_conformance
open Support
open Case

let ada w = World.person_did w.A.world "ada"
let anchored = [ Page_anchored_text.media_type ]
let description = [ Definitions_schemas.Get_resource_response.media_type ]
let asking w id accept = A.content w ~headers:(Accept.headers accept) id

(* A resource that has what a case holds: its id. *)
let holding w held =
  let folder = "file://choice/" ^ Fresh.uuid () in
  match held with
  | [] -> failwith "a case holds nothing"
  | (display : Accept.Cases.representations_item) :: others ->
      let id =
        A.created w (ada w)
          (("format", display.media_type)
          :: fields "Chosen" (folder // display.name))
          (Accept.bytes_of display)
      in
      List.iter
        (fun (one : Accept.Cases.representations_item) ->
          let bytes = Accept.bytes_of one and rel = Accept.rel one in
          if rel = Page_anchored_text.rel then
            ignore (A.read_as w (ada w) id bytes : string)
          else
            let reply =
              A.add w (ada w) id
                [
                  ("storageUri", folder // one.name);
                  ("format", one.media_type);
                  ("rel", rel);
                ]
                bytes
            in
            Check.equal (one.name ^ ", added") (`Int 200) (`Int reply.status))
        others;
      id

(* The description of the resource [id]: what `browse:resource-requested`
   answers of it, and its annotations. *)
let described w id () =
  let browsed =
    A.ask (A.person w "reader") "browse:resource-requested" (on id)
  in
  `Assoc
    [ ("resource", Check.at browsed [ "resource" ]); ("annotations", `List []) ]

let as_the_cases_say w =
  Accept.each_case ~holding:(holding w) (fun id case ->
      Accept.holds case.why id case (asking w id case.accept)
        ~described:(described w id))

(* Fail unless [reply] is [bytes], of [media_type], chosen by its `Accept`. *)
let is what media_type bytes (reply : Call.reply) =
  Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
  Check.equal (what ^ ": its bytes") (str bytes) (str reply.text);
  Check.equal
    (what ^ ": its media type")
    (str media_type)
    (header reply "content-type");
  Accept.says_which what ~named:false (A.sha256 bytes) reply

(* What is answered is what there is by then. *)
let of_its_present_content w =
  let uri = "file://choice/present.pdf" in
  let first = "%PDF-1.7 as it was" in
  let second = first ^ ", drawn again" in
  let id =
    A.created w (ada w)
      (("format", "application/pdf") :: fields "Present" uri)
      first
  in
  let turned_to = renewed w (A.person w "editor") id uri in
  let is_text what text =
    is what Page_anchored_text.media_type text (asking w id anchored)
  and not_yet what =
    holds_http_error what "content-text-not-yet"
      [ ("id", id) ]
      (asking w id anchored)
  in
  not_yet "before anybody has read it";
  let of_first = Page_anchored_text.saying "As it was" in
  ignore (A.read_as w (ada w) id of_first : string);
  is_text "once somebody has" of_first;
  turned_to second;
  not_yet "once it has new content";
  let declined = Page_anchored_text.declining "no-text-layer" in
  ignore (A.read_as w (ada w) id declined : string);
  is_text "once a reader found no text in that" declined;
  turned_to first;
  is_text "once it has the first again" of_first

(* A paper, a picture of it, and a read that asks for the picture. *)
let paper = "%PDF-1.7 a paper"
let picture = "\x89PNG\r\n\x1a\na picture of the paper"

let paper_and_picture w name =
  let place kind = Printf.sprintf "file://choice/%s.%s" name kind in
  let id =
    A.created w (ada w)
      (("format", "application/pdf") :: fields name (place "pdf"))
      paper
  in
  let reply =
    A.add w (ada w) id
      [
        ("storageUri", place "png");
        ("format", "image/png");
        ("rel", "thumbnail");
      ]
      picture
  in
  Check.equal "the picture, added" (`Int 200) (`Int reply.status);
  id

let of_picture = [ "image/png" ]

let named_whatever_is_accepted w =
  let id = paper_and_picture w "named" in
  let other = A.sha256 "other bytes" in
  List.iter
    (fun (what, accept) ->
      let named checksum =
        A.content w ~checksum ~headers:(Accept.headers accept) id
      in
      let reply = named (A.sha256 paper) in
      Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
      Check.equal (what ^ ": its bytes") (str paper) (str reply.text);
      Accept.says_which what ~named:true (A.sha256 paper) reply;
      holds_http_error
        (what ^ ": a checksum it has none of")
        "content-no-checksum"
        [ ("id", id); ("checksum", other) ]
        (named other))
    [
      ("asking for the picture", of_picture);
      ("asking for the description", description);
    ]

let ranged range accept = ("range", range) :: Accept.headers accept

let range_of_the_chosen w =
  let id = paper_and_picture w "ranged" in
  let asking range = A.content w ~headers:(ranged range of_picture) id in
  let holds what =
    Byte_range.holds what ~media_type:"image/png" ~bytes:picture
  in
  let part = asking "bytes=1-3" in
  holds "a range of the picture" (Part (1, 3)) part;
  Accept.says_which "a range of the picture" ~named:false (A.sha256 picture)
    part;
  holds "a range past its end" Not_satisfiable (asking "bytes=5000-")

let no_range_of_the_description w =
  let id = paper_and_picture w "described" in
  List.iter
    (fun range ->
      Accept.describes ("asking for " ^ range) (described w id ())
        (A.content w ~headers:(ranged range description) id))
    [ "bytes=0-4"; "bytes=5000-" ]

let tests implementations =
  with_archivist implementations "which representation is answered"
    [
      case
        "the one its Accept prefers, or a 406 that says why there is none \
         (definitions/tables/archivist/accept_cases.ml)"
        as_the_cases_say;
      case
        "an anchored text once there is one of the resource's present content, \
         a reader's finding of none among them, and a 406 until then"
        of_its_present_content;
      case "the one a checksum names, whatever the Accept"
        named_whatever_is_accepted;
      case "a range of the one its Accept prefers" range_of_the_chosen;
      case "the whole description, whatever range is asked for"
        no_range_of_the_description;
    ]
