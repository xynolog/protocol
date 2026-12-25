(* annotations/svg-size-cases.json states the size of an SVG by its root
   element's width, height and viewBox. Each case is worked out here as CSS
   Values and Units reads a length, and as SVG 2 section 8.12 and CSS Images 3
   section 4.3 size an image, in the 300 by 150 pixels HTML gives one by
   default. *)

let file = "annotations/svg-size-cases.json"
let is_space = function ' ' | '\t' | '\n' | '\r' -> true | _ -> false

(* Where a run of the characters [held] holds, from [at], ends. *)
let rec past held text at =
  if at < String.length text && held text.[at] then past held text (at + 1)
  else at

let past_spaces = past is_space
let past_digits = past (function '0' .. '9' -> true | _ -> false)

let past_one held text at =
  if at < String.length text && held text.[at] then at + 1 else at

let past_sign = past_one (function '+' | '-' -> true | _ -> false)

(* The number [text] has at [at], and where it ends. *)
let number text at =
  let start = past_sign text at in
  let whole = past_digits text start in
  let digits =
    let point = past_one (( = ) '.') text whole in
    let fraction = past_digits text point in
    if fraction > point then fraction else whole
  in
  if digits = start then None
  else
    let e = past_one (function 'e' | 'E' -> true | _ -> false) text digits in
    let power = past_sign text e in
    let exponent = past_digits text power in
    let last = if e > digits && exponent > power then exponent else digits in
    Some (float_of_string (String.sub text at (last - at)), last)

(* What a number in each unit comes to in pixels. *)
let units =
  let pixels per value = value *. per in
  let to_the_inch count value = value *. 96. /. count in
  [
    ("", pixels 1.);
    ("px", pixels 1.);
    ("in", pixels 96.);
    ("pc", pixels 16.);
    ("em", pixels 16.);
    ("rem", pixels 16.);
    ("cm", to_the_inch 2.54);
    ("mm", to_the_inch 25.4);
    ("q", to_the_inch 101.6);
    ("pt", to_the_inch 72.);
  ]

(* The pixels of a length; none of what is no length, or is below 0. *)
let length text =
  Option.bind
    (number text (past_spaces text 0))
    (fun (value, last) ->
      let ends = past (fun c -> not (is_space c)) text last in
      let unit = String.lowercase_ascii (String.sub text last (ends - last)) in
      if value < 0. || past_spaces text ends < String.length text then None
      else Option.map (fun pixels -> pixels value) (List.assoc_opt unit units))

(* The width to the height a viewBox states. *)
let ratio text =
  let rec numbers count at =
    if count = 0 then
      if past_spaces text at = String.length text then Some [] else None
    else
      Option.bind (number text at) (fun (value, last) ->
          let next =
            past_spaces text (past_one (( = ) ',') text (past_spaces text last))
          in
          let next = if count = 1 then last else next in
          Option.map (List.cons value) (numbers (count - 1) next))
  in
  match numbers 4 (past_spaces text 0) with
  | Some [ _; _; width; height ] when width > 0. && height > 0. ->
      Some (width /. height)
  | _ -> None

let size ~width ~height ~view_box =
  match
    ( Option.bind width length,
      Option.bind height length,
      Option.bind view_box ratio )
  with
  | Some width, Some height, _ -> (width, height)
  | Some width, None, Some ratio -> (width, width /. ratio)
  | None, Some height, Some ratio -> (height *. ratio, height)
  | Some width, None, None -> (width, 150.)
  | None, Some height, None -> (300., height)
  | None, None, Some ratio when ratio > 2. -> (300., 300. /. ratio)
  | None, None, Some ratio -> (150. *. ratio, 150.)
  | None, None, None -> (300., 150.)

let refusals (table : Tables.Annotations_svg_size_cases.t) =
  List.concat
    (List.mapi
       (fun i
            ({ width; height; view_box; size = stated; _ } :
              Tables.Annotations_svg_size_cases.cases_item) ->
         let found = size ~width ~height ~view_box in
         if found = (stated.width, stated.height) then []
         else
           [
             {
               Decode.file;
               pointer = Printf.sprintf "/cases/%d/size" i;
               message =
                 Printf.sprintf
                   "is %g by %g by SVG 2 and CSS Images 3, where the case says \
                    %g by %g"
                   (fst found) (snd found) stated.width stated.height;
             };
           ])
       table.cases)
