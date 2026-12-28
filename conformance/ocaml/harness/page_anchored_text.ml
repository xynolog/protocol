(* A resource's anchored text, as a reader takes it: which one, as
   definitions/tables/text/anchored_text_cases.ml says, and its file, held to
   PageAnchoredText and unpacked as definitions/tables/text/unpack_cases.ml
   says. And one a suite writes, and what an upload states of it. *)

open Yojson.Safe.Util

let media_type = "application/vnd.xynolog.anchored-text+json"
let rel = "anchored-text"

(* The URI of the schema an anchored text's bytes are. *)
let shape () =
  match Protocol.json_of "components/schemas/PageAnchoredText.json" with
  | Some schema -> member "$id" schema
  | None -> failwith "the protocol has no PageAnchoredText"

(* Every reason a text says it is none for. *)
let decline_reasons () =
  List.map to_string
    (Check.list
       (Protocol.component_json Gateway "ExtractionDeclinedReason")
       [ "enum" ])

let number : Yojson.Safe.t -> float = function
  | `Int n -> float_of_int n
  | `Intlit digits -> float_of_string digits
  | `Float n -> n
  | other -> failwith (Check.shown other ^ " is no number")

(* A word of [line], as the item it is of a text of [length] code points. *)
let item length line word =
  match to_list word with
  | [ x; width; start; end_ ]
    when Float.is_integer (number start)
         && Float.is_integer (number end_)
         && 0. <= number start
         && number start < number end_
         && number end_ <= length ->
      `Assoc
        [
          ("start", start);
          ("end", end_);
          ("page", member "p" line);
          ("x", x);
          ("y", member "y" line);
          ("width", width);
          ("height", member "h" line);
        ]
  | _ -> failwith (Check.shown word ^ " is no stretch of the text")

(* The ExtractionOutcome a file unpacks to. A failure says why the file is
   refused. *)
let unpacked packed =
  let file =
    match Yojson.Safe.from_string packed with
    | file -> file
    | exception Yojson.Json_error said -> failwith ("no JSON: " ^ said)
  in
  (match Protocol.against "PageAnchoredText" file with
  | [] -> ()
  | refusals -> failwith ("no PageAnchoredText: " ^ String.concat "; " refusals));
  match member "declined" file with
  | `Null ->
      let text = to_string (member "text" file) in
      let length = float_of_int (List.length (Anthropic.code_points text)) in
      let items line =
        List.map (item length line) (to_list (member "words" line))
      in
      `Assoc
        (("kind", `String "extracted")
        :: ( "items",
             `List (List.concat_map items (to_list (member "lines" file))) )
        :: List.remove_assoc "lines" (to_assoc file))
  | reason -> `Assoc [ ("kind", `String "declined"); ("declined", reason) ]

let cases_checked =
  lazy
    (List.iter
       (fun (c : Xynolog_protocol.Tables.Text_unpack_cases.cases_item) ->
         let case why = "definitions/tables/text/unpack_cases.ml: " ^ why in
         match c with
         | Unpacked { why; packed; unpacked = stated } ->
             Check.equal (case why) stated (unpacked packed)
         | Refused { why; packed } -> (
             match unpacked packed with
             | exception Failure _ -> ()
             | outcome ->
                 failwith
                   (Printf.sprintf "%s: refused, and it unpacked to %s"
                      (case why) (Check.shown outcome))))
       (Protocol.tables ()).text_unpack_cases.cases)

let is_derived media_type =
  let base =
    String.lowercase_ascii
      (String.trim (List.hd (String.split_on_char ';' media_type)))
  in
  List.exists
    (fun (row : Xynolog_protocol.Tables.Media_types_registry.media_types_item)
       -> row.media_type = base && row.text_source = "derived")
    (Protocol.tables ()).media_types_registry.media_types

(* The checksum of the anchored text a reader of [resource], a descriptor,
   takes, or why there is none. *)
let taken resource :
    ( string,
      Xynolog_protocol.Tables.Text_anchored_text_cases.absent_absent )
    result =
  match Protocol.display resource with
  | Some display when is_derived (to_string (member "mediaType" display)) -> (
      let of_its_content representation =
        member "rel" representation = `String rel
        && member "contentChecksum" representation <> `Null
        && member "contentChecksum" representation = member "checksum" display
      in
      match
        List.find_opt of_its_content
          (to_list (member "representations" resource))
      with
      | Some text -> Ok (to_string (member "checksum" text))
      | None -> Error Not_yet)
  | _ -> Error No_map

let taking_checked =
  lazy
    (List.iter
       (fun (c : Xynolog_protocol.Tables.Text_anchored_text_cases.cases_item) ->
         let why, resource, stated =
           match c with
           | Taken { why; resource; taken } -> (why, resource, Ok taken)
           | Absent { why; resource; absent } -> (why, resource, Error absent)
         in
         Check.that
           ("definitions/tables/text/anchored_text_cases.ml: " ^ why)
           (taken resource = stated))
       (Protocol.tables ()).text_anchored_text_cases.cases)

(* The bytes of an anchored text that says [words], one word of a page: a
   transcription, unless [method_] says how else it was got. *)
let saying ?(method_ = "transcribed") words =
  Yojson.Safe.to_string
    (`Assoc
       [
         ("text", `String words);
         ( "lines",
           `List
             [
               `Assoc
                 [
                   ("p", `Int 1);
                   ("y", `Int 700);
                   ("h", `Int 12);
                   ( "words",
                     `List
                       [
                         `List
                           [
                             `Int 72;
                             `Int 30;
                             `Int 0;
                             `Int (List.length (Anthropic.code_points words));
                           ];
                       ] );
                 ];
             ] );
         ("method", `String method_);
       ])

(* The bytes of one that says its document was declined for [reason]. *)
let declining reason =
  Yojson.Safe.to_string (`Assoc [ ("declined", `String reason) ])

(* What an upload states of an anchored text read from content of
   [content_checksum], in place of the one of [replaces]. *)
let stated ?replaces ?language ?instrument content_checksum =
  let given name = Option.fold ~none:[] ~some:(fun v -> [ (name, v) ]) in
  [
    ("format", media_type); ("rel", rel); ("contentChecksum", content_checksum);
  ]
  @ given "replaces" replaces @ given "language" language
  @ given "instrument" (Option.map Yojson.Safe.to_string instrument)
