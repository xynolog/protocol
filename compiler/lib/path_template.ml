(* A path a table writes with a part in braces for each thing that differs from
   one file to the next: `resources/{shard}/{resourceId}/{eventFile}`. *)

type part = Text of string | Hole of string

let parts template =
  List.map
    (function
      | `Text text -> Text text
      | `Delim group ->
          let written = Re.Group.get group 0 in
          Hole (String.sub written 1 (String.length written - 2)))
    (Re.split_full
       (Re.compile
          (Re.seq
             [ Re.char '{'; Re.rep1 (Re.compl [ Re.char '}' ]); Re.char '}' ]))
       template)

let holes template =
  List.filter_map
    (function Hole name -> Some name | Text _ -> None)
    (parts template)

(* The path of [template] whose holes are filled by [fill]. *)
let filled template fill =
  String.concat ""
    (List.map
       (function
         | Text text -> text
         | Hole name -> (
             match List.assoc_opt name fill with
             | Some text -> text
             | None ->
                 invalid_arg (template ^ " is given nothing for {" ^ name ^ "}")
             ))
       (parts template))

(* Each way [path] is one of [template]'s: what fills each hole, each a text
   the hole [accepts]. *)
let readings ~accepts template path =
  let rec read parts path =
    let after n = String.sub path n (String.length path - n) in
    match parts with
    | [] -> if path = "" then [ [] ] else []
    | Text text :: rest ->
        if String.starts_with ~prefix:text path then
          read rest (after (String.length text))
        else []
    | Hole name :: rest ->
        let ends_before path =
          match rest with
          | [] -> path = ""
          | Text text :: _ -> String.starts_with ~prefix:text path
          | Hole _ :: _ -> true
        in
        List.concat
          (List.init (String.length path) (fun i ->
               let text = String.sub path 0 (i + 1) in
               if ends_before (after (i + 1)) && accepts name text then
                 List.map (List.cons (name, text)) (read rest (after (i + 1)))
               else []))
  in
  read (parts template) path
