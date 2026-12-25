(* annotations/media-fragment-cases.json states the part of a recording a
   FragmentSelector's value finds, and the value written of a span of one.
   Each case is worked out here: a value read as Media Fragments URI 1.0
   (basic) reads one, split and decoded by its sections 5.1.1 and 5.1.2, its
   times and its rectangle by 4.2.1 and 4.2.2, and what counts for nothing by
   6.2; and a span written as the table's own comment says. *)

module T = Tables.Annotations_media_fragment_cases

let file = "annotations/media-fragment-cases.json"
let greatest = 9007199254740991
let pattern text = Re.compile (Re.whole_string (Re.Perl.re text))

let hexadecimal = function
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0')
  | 'a' .. 'f' as c -> Some (Char.code c - Char.code 'a' + 10)
  | 'A' .. 'F' as c -> Some (Char.code c - Char.code 'A' + 10)
  | _ -> None

(* [text] with each % and its two hexadecimal digits the byte they stand for;
   none where a % has no two, or the bytes are then no UTF-8. *)
let decoded text =
  let bytes = Buffer.create (String.length text) in
  let digit at =
    if at < String.length text then hexadecimal text.[at] else None
  in
  let rec from at =
    if at = String.length text then Some (Buffer.contents bytes)
    else if text.[at] <> '%' then (
      Buffer.add_char bytes text.[at];
      from (at + 1))
    else
      match (digit (at + 1), digit (at + 2)) with
      | Some high, Some low ->
          Buffer.add_char bytes (Char.chr ((16 * high) + low));
          from (at + 3)
      | _ -> None
  in
  Option.bind (from 0) (fun text ->
      if String.is_valid_utf_8 text then Some text else None)

(* The names and values of a fragment, decoded, in its order. *)
let pairs fragment =
  List.filter_map
    (fun piece ->
      let name, value =
        match String.index_opt piece '=' with
        | None -> (piece, "")
        | Some at ->
            ( String.sub piece 0 at,
              String.sub piece (at + 1) (String.length piece - at - 1) )
      in
      match (decoded name, decoded value) with
      | Some name, Some value -> Some (name, value)
      | _ -> None)
    (String.split_on_char '&' fragment)

let is_time =
  let sixty = "[0-5][0-9]" in
  pattern
    (Printf.sprintf "(?:[0-9]+|%s:%s|[0-9]+:%s:%s)(?:\\.[0-9]*)?" sixty sixty
       sixty sixty)

(* The seconds of a time. *)
let time text =
  if not (Re.execp is_time text) then None
  else
    let seconds =
      List.fold_left
        (fun total part -> (total *. 60.) +. float_of_string part)
        0.
        (String.split_on_char ':' text)
    in
    if Float.is_finite seconds then Some seconds else None

(* The start and the end a [t] states, none for an end it leaves out. *)
let span text =
  let times =
    if String.starts_with ~prefix:"npt:" text then
      String.sub text 4 (String.length text - 4)
    else text
  in
  match String.split_on_char ',' times with
  | [ start ] -> Option.map (fun start -> (start, None)) (time start)
  | [ start; ends ] -> (
      match ((if start = "" then Some 0. else time start), time ends) with
      | Some start, Some ends when start < ends -> Some (start, Some ends)
      | _ -> None)
  | _ -> None

let is_whole = pattern "[0-9]+"

let whole text =
  if not (Re.execp is_whole text) then None
  else
    Option.bind (int_of_string_opt text) (fun number ->
        if number <= greatest then Some number else None)

(* The rectangle an [xywh] states. *)
let region text : T.region option =
  let stated =
    match String.split_on_char ':' text with
    | [ numbers ] | [ "pixel"; numbers ] -> Some (T.Pixel, numbers)
    | [ "percent"; numbers ] -> Some (T.Percent, numbers)
    | _ -> None
  in
  Option.bind stated (fun (unit, numbers) ->
      match List.map whole (String.split_on_char ',' numbers) with
      | [ Some x; Some y; Some width; Some height ]
        when width > 0 && height > 0
             && (unit = T.Pixel || (x + width <= 100 && y + height <= 100)) ->
          Some { T.unit; x; y; width; height }
      | _ -> None)

let read fragment : T.found option =
  let pairs = pairs fragment in
  let last name reading =
    List.fold_left
      (fun found (named, value) ->
        match if named = name then reading value else None with
        | Some _ as later -> later
        | None -> found)
      None pairs
  in
  match (last "t" span, last "xywh" region) with
  | None, None -> None
  | None, region -> Some { start = 0.; end_ = None; region }
  | Some (start, end_), region -> Some { start; end_; region }

(* The milliseconds nearest [seconds], a half going up. *)
let milliseconds seconds =
  let product = seconds *. 1000. in
  let below = Float.floor product in
  if product -. below < 0.5 then below else below +. 1.

let written start ends =
  let first = milliseconds start and last = milliseconds ends in
  if start < 0. || first >= last || last > float_of_int greatest then None
  else
    let seconds milliseconds =
      let milliseconds = int_of_float milliseconds in
      let whole = milliseconds / 1000 and left = milliseconds mod 1000 in
      if left = 0 then string_of_int whole
      else if left mod 100 = 0 then Printf.sprintf "%d.%d" whole (left / 100)
      else if left mod 10 = 0 then Printf.sprintf "%d.%02d" whole (left / 10)
      else Printf.sprintf "%d.%03d" whole left
    in
    Some (Printf.sprintf "t=%s,%s" (seconds first) (seconds last))

let shown_part : T.found option -> string = function
  | None -> "nothing"
  | Some { start; end_; region } ->
      Printf.sprintf "%.17g to %s%s" start
        (match end_ with
        | Some ends -> Printf.sprintf "%.17g" ends
        | None -> "the end")
        (match region with
        | None -> ""
        | Some { unit; x; y; width; height } ->
            Printf.sprintf " in %d,%d,%d,%d %s" x y width height
              (match unit with Pixel -> "pixels" | Percent -> "percent"))

let shown_value = Option.value ~default:"nothing"

let refusals (table : T.t) =
  let refusal pointer message = { Decode.file; pointer; message } in
  let differing i list shown worked_out stated by =
    if worked_out = stated then None
    else
      Some
        (refusal
           (Printf.sprintf "/%s/%d" list i)
           (Printf.sprintf "is %s by %s, where the case says %s"
              (shown worked_out) by (shown stated)))
  in
  List.filter_map Fun.id
    (List.mapi
       (fun i (case : T.read_item) ->
         differing i "read" shown_part (read case.fragment) case.found
           "Media Fragments URI 1.0")
       table.read
    @ List.mapi
        (fun i (case : T.written_item) ->
          differing i "written" shown_value
            (written case.start case.end_)
            case.fragment "the table's comment")
        table.written)
