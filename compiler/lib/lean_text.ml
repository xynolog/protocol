(* A module of Lean's (lean/), read as text, so that a contract page can be held
   to it with no Lean. *)

let refusal file message = { Decode.file; pointer = ""; message }

(* The text of [file], under the repository's [root]. *)
let read ~root file =
  let path = Filename.concat root file in
  if Sys.file_exists path then
    Ok (In_channel.with_open_bin path In_channel.input_all)
  else Error [ refusal file "is missing" ]

(* Each doc comment of [text]: its paragraphs, each on one line, and what comes
   after it. *)
let comments text =
  let comment =
    Re.(compile (seq [ str "/-- "; group (non_greedy (rep any)); str " -/\n" ]))
  in
  List.map
    (fun found ->
      let stop = Re.Group.stop found 0 in
      ( List.map
          (fun paragraph ->
            String.concat " " (String.split_on_char '\n' paragraph))
          (Re.split (Re.compile (Re.str "\n\n")) (Re.Group.get found 1)),
        String.sub text stop (String.length text - stop) ))
    (Re.all comment text)

(* Each paragraph of a doc comment of [text] that is something written, in
   backticks, a colon, and what that is: the two. *)
let said text =
  let row =
    Re.(
      compile
        (seq
           [
             bos;
             char '`';
             group (rep1 (compl [ char '`' ]));
             str "`: ";
             group (rep1 any);
             eos;
           ]))
  in
  List.concat_map
    (fun (paragraphs, _) ->
      List.filter_map
        (fun paragraph ->
          Option.map
            (fun found -> (Re.Group.get found 1, Re.Group.get found 2))
            (Re.exec_opt row paragraph))
        paragraphs)
    (comments text)

let code text = "`" ^ text ^ "`"

(* A table, as a page has it. *)
let table headings rows =
  let cell = function "" -> " " | text -> " " ^ text ^ " " in
  let row cells = "|" ^ String.concat "|" (List.map cell cells) ^ "|" in
  String.concat "\n"
    (row headings
    :: ("|" ^ String.concat "|" (List.map (fun _ -> "---") headings) ^ "|")
    :: List.map row rows)
