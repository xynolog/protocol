(* A JSON value as YAML, as a person writes it: each member and each item on a
   line of its own, two spaces further in than what holds it. *)

(* A text is written bare where YAML reads it as that text, and as JSON writes
   it anywhere else. *)
let bare =
  let start = Re.alt [ Re.rg 'a' 'z'; Re.rg 'A' 'Z' ] in
  let rest = Re.alt [ start; Re.rg '0' '9'; Re.set "_./-" ] in
  Re.compile
    (Re.whole_string
       (Re.seq
          [ start; Re.rep rest; Re.rep (Re.seq [ Re.char ' '; Re.rep1 rest ]) ]))

let read_otherwise =
  [ "true"; "false"; "null"; "yes"; "no"; "on"; "off"; "y"; "n" ]

let text written =
  if
    Re.execp bare written
    && not (List.mem (String.lowercase_ascii written) read_otherwise)
  then written
  else Yojson.Safe.to_string (`String written)

let rec lines : Yojson.Safe.t -> string list = function
  | `Assoc (_ :: _ as members) ->
      List.concat_map
        (fun (name, value) -> under (text name ^ ":") value)
        members
  | `List (_ :: _ as items) ->
      List.concat_map
        (fun item ->
          match lines item with
          | first :: rest -> ("- " ^ first) :: List.map (( ^ ) "  ") rest
          | [] -> [])
        items
  | `String written -> [ text written ]
  | value -> [ Yojson.Safe.to_string value ]

and under name : Yojson.Safe.t -> string list = function
  | (`Assoc (_ :: _) | `List (_ :: _)) as value ->
      name :: List.map (( ^ ) "  ") (lines value)
  | value -> [ name ^ " " ^ String.concat "" (lines value) ]

let of_json value = String.concat "\n" (lines value) ^ "\n"
