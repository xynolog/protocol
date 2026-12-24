(* The file of an anchored text, as a reader takes it: held to
   PageAnchoredText, and unpacked as definitions/tables/text/unpack_cases.ml
   says. *)

open Yojson.Safe.Util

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
