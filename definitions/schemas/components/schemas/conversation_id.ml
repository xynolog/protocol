open Xynolog_protocol_schema

(* The names an id may not be, of those its characters can spell: a git
   repository that holds a folder of such a name cannot be checked out on
   Windows. Windows keeps all of them but `lpt0` for itself (Microsoft, "Naming
   Files, Paths, and Namespaces"), and Git for Windows refuses `lpt0` as well
   (`is_valid_win32_path` in its compat/mingw.c). Neither refuses `com0`. *)
let refused_on_windows =
  let numbered word first =
    List.init (10 - first) (fun n -> word ^ string_of_int (first + n))
  in
  [ "aux"; "con"; "nul"; "prn" ] @ numbered "com" 1 @ numbered "lpt" 0

(* A character of an id that is none of [but], as a pattern writes it. *)
let character ~but =
  let rec stretch (first, last) =
    if first > last then ""
    else
      match List.find_opt (fun c -> first <= c && c <= last) but with
      | Some c ->
          let beside step = Char.chr (Char.code c + step) in
          stretch (first, beside (-1)) ^ stretch (beside 1, last)
      | None when first = last -> String.make 1 first
      | None -> Printf.sprintf "%c-%c" first last
  in
  "["
  ^ String.concat ""
      (List.map stretch [ ('a', 'z'); ('0', '9'); ('_', '_'); ('-', '-') ])
  ^ "]"

let any = character ~but:[]

(* [length] characters of an id that together are none of [names], each of
   which has as many. *)
let rec none_of names length =
  let after first =
    List.filter_map
      (fun name ->
        if name.[0] = first then Some (String.sub name 1 (length - 1)) else None)
      names
  in
  let firsts = List.sort_uniq compare (List.map (fun name -> name.[0]) names) in
  if length = 1 then character ~but:firsts
  else
    let rest =
      if length = 2 then any else Printf.sprintf "%s{%d}" any (length - 1)
    in
    "("
    ^ String.concat "|"
        ((character ~but:firsts ^ rest)
        :: List.map
             (fun first ->
               String.make 1 first ^ none_of (after first) (length - 1))
             firsts)
    ^ ")"

(* A conversation's id, as a pattern writes it inside another. A refused name
   has three characters or four, so an id of any other length is none. The
   pattern has no lookahead, which not every regular expression engine has. *)
let id =
  let none_refused length =
    none_of
      (List.filter (fun name -> String.length name = length) refused_on_windows)
      length
  in
  Printf.sprintf "(%s{1,2}|%s|%s|%s{5,128})" any (none_refused 3)
    (none_refused 4) any

let v =
  Author.component "ConversationId"
    (Author.schema
       ~description:
         "A conversation's id: a name, never a path. 1 to 128 of the letters \
          `a`–`z`, the digits, `_` and `-`. It names the folder the \
          conversation is kept in, and has no capital, since a file system may \
          ignore case: two ids that differed in nothing else would name one \
          folder. Nor is it `aux`, `con`, `nul`, `prn`, `com1` to `com9` or \
          `lpt0` to `lpt9`: a knowledge base with a folder of such a name \
          cannot be checked out on Windows. A longer id may begin with one. \
          Whoever begins a conversation chooses its id, and another \
          conversation of the knowledge base has another."
       ~type_:[ String ]
       ~pattern:("^" ^ id ^ "$")
       ())
