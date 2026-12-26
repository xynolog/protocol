(* The id an annotation has by what it is
   (definitions/tables/annotations/id_cases.ml), worked out by the suites'
   own hand. *)

(* A string in the canonical form definitions/tables/annotations/id_cases.ml
   states: a double quote and a backslash escaped, the five control
   characters that have a short escape written so, every other below U+0020
   as \u and four lower-case hexadecimal digits, and every other character
   as itself. *)
let canonical_string text =
  let out = Buffer.create (String.length text + 2) in
  Buffer.add_char out '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string out "\\\""
      | '\\' -> Buffer.add_string out "\\\\"
      | '\b' -> Buffer.add_string out "\\b"
      | '\t' -> Buffer.add_string out "\\t"
      | '\n' -> Buffer.add_string out "\\n"
      | '\012' -> Buffer.add_string out "\\f"
      | '\r' -> Buffer.add_string out "\\r"
      | c when Char.code c < 0x20 ->
          Buffer.add_string out (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char out c)
    text;
  Buffer.add_char out '"';
  Buffer.contents out

(* A body that holds a whole number past 2^53 in magnitude: the annotation
   is not built (definitions/tables/annotations/id_cases.ml). *)
exception Past_2_53 of string

(* The exact value a number's text states, when it is a whole one: its sign
   and its digits, with no leading zero. None when it has a fraction. *)
let whole_of_text text =
  let negative = text <> "" && text.[0] = '-' in
  let text =
    if negative then String.sub text 1 (String.length text - 1) else text
  in
  let mantissa, exponent =
    match String.index_from_opt (String.lowercase_ascii text) 0 'e' with
    | Some e ->
        ( String.sub text 0 e,
          int_of_string
            (let p = String.sub text (e + 1) (String.length text - e - 1) in
             if p <> "" && p.[0] = '+' then String.sub p 1 (String.length p - 1)
             else p) )
    | None -> (text, 0)
  in
  let whole, fraction =
    match String.index_opt mantissa '.' with
    | Some d ->
        ( String.sub mantissa 0 d,
          String.sub mantissa (d + 1) (String.length mantissa - d - 1) )
    | None -> (mantissa, "")
  in
  let digits = whole ^ fraction and shift = exponent - String.length fraction in
  let digits =
    if shift >= 0 then Some (digits ^ String.make shift '0')
    else
      let cut = String.length digits + shift in
      if cut < 0 then
        if String.for_all (( = ) '0') digits then Some "0" else None
      else if String.for_all (( = ) '0') (String.sub digits cut (-shift)) then
        Some (String.sub digits 0 cut)
      else None
  in
  Option.map
    (fun digits ->
      let rec strip i =
        if i < String.length digits - 1 && digits.[i] = '0' then strip (i + 1)
        else i
      in
      let i = if digits = "" then 0 else strip 0 in
      let digits =
        if digits = "" then "0"
        else String.sub digits i (String.length digits - i)
      in
      (negative && digits <> "0", digits))
    digits

(* A whole number's digits, or [Past_2_53] when its magnitude is past 2^53. *)
let whole_digits text (negative, digits) =
  let bound = "9007199254740992" in
  let past =
    String.length digits > String.length bound
    || (String.length digits = String.length bound && digits > bound)
  in
  if past then raise (Past_2_53 text)
  else (if negative then "-" else "") ^ digits

(* What the annotation an id is worked out from is, in the canonical form
   definitions/tables/annotations/id_cases.ml states: no white space, the
   members of every object in order of their names by code point (their UTF-8
   bytes) at every depth, arrays in their own order, whole numbers as their
   digits, at their exact value. *)
let rec canonical : Yojson.Safe.t -> string = function
  | `Assoc members ->
      "{"
      ^ String.concat ","
          (List.map
             (fun (name, value) ->
               canonical_string name ^ ":" ^ canonical value)
             (List.sort (fun (a, _) (b, _) -> String.compare a b) members))
      ^ "}"
  | `List items -> "[" ^ String.concat "," (List.map canonical items) ^ "]"
  | `String text -> canonical_string text
  | `Int n ->
      let text = string_of_int n in
      whole_digits text (n < 0, string_of_int (abs n))
  | `Intlit text as number -> (
      match whole_of_text text with
      | Some whole -> whole_digits text whole
      | None ->
          failwith
            ("definitions/tables/annotations/id_cases.ml states no canonical \
              form of "
            ^ Yojson.Safe.to_string number))
  | `Float f when Float.is_integer f ->
      let text = Printf.sprintf "%.0f" f in
      whole_digits text (f < 0., Printf.sprintf "%.0f" (Float.abs f))
  | `Bool b -> string_of_bool b
  | `Null -> "null"
  | other ->
      failwith
        ("definitions/tables/annotations/id_cases.ml states no canonical form \
          of "
        ^ Yojson.Safe.to_string other)

(* The id of an annotation, derived from what it is as
   definitions/tables/annotations/id_cases.ml states: for an annotation whose
   resource a case learns only as it runs, and so cannot state its id
   beforehand. [body] is left out for an annotation that has none. The
   Worker's yield file holds this to every case of that table. *)
let derived ?body resource_id motivation anchor =
  let identity =
    `Assoc
      ([
         ("resourceId", `String resource_id);
         ("motivation", `String motivation);
         ("anchor", anchor);
       ]
      @ match body with Some b -> [ ("body", b) ] | None -> [])
  in
  String.sub
    (Base64.encode_string ~pad:false ~alphabet:Base64.uri_safe_alphabet
       (Digestif.SHA256.to_raw_string
          (Digestif.SHA256.digest_string (canonical identity))))
    0 21
