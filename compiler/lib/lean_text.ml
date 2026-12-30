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

let name = Re.(rep1 (alt [ alnum; char '_' ]))

(* The line of a module after which [page] shows what it says, to the next such
   line or to its end. *)
let mark page =
  Printf.sprintf "/-! %s shows what follows, as it is here. -/"
    (Filename.basename page)

(* Each block of a module that [page] shows, by the first thing it says what is,
   and where. *)
let blocks page (file, text) =
  let first =
    Re.(compile (seq [ str "def "; group (rep1 (alt [ name; char '.' ])) ]))
  in
  let of_mark text =
    let shown =
      List.hd (Re.split_delim (Re.compile (Re.str "\n\nend Xynolog.")) text)
    in
    let shown = String.trim shown in
    Option.map
      (fun found ->
        (Re.Group.get found 1 ^ " of " ^ file, "```lean\n" ^ shown ^ "\n```"))
      (Re.exec_opt first shown)
  in
  match Re.split_delim (Re.compile (Re.str (mark page))) text with
  | _ :: (_ :: _ as marked)
    when List.for_all (fun text -> of_mark text <> None) marked ->
      Ok (List.filter_map of_mark marked)
  | _ ->
      Error [ refusal file (Printf.sprintf "has nothing after %S" (mark page)) ]

(* What is promised, and the theorem that it is proved as. *)
let promises (_, text) =
  let theorem = Re.(compile (seq [ bos; str "theorem "; group name ])) in
  List.filter_map
    (fun (said, after) ->
      match (Re.exec_opt theorem after, said) with
      | Some found, first :: _ when String.starts_with ~prefix:"**" first ->
          Some [ String.concat " " said; code (Re.Group.get found 1) ]
      | _ -> None)
    (comments text)

(* What [page], under the repository's [root], does not show of [printed], each
   by what it is, and any other block in Lean's notation. *)
let unshown ~root page printed =
  match read ~root page with
  | Error refusals -> refusals
  | Ok text ->
      let missing, rest =
        List.fold_left
          (fun (missing, text) (name, part) ->
            let shown = Re.compile (Re.str ("\n" ^ part ^ "\n")) in
            if Re.execp shown text then
              (missing, Re.replace_string ~all:false shown ~by:"\n" text)
            else
              ( refusal page
                  (Printf.sprintf "does not show %s as printed:\n%s" name part)
                :: missing,
                text ))
          ([], text) printed
      in
      List.rev missing
      @
      if Re.execp (Re.compile (Re.str "```lean")) rest then
        [
          refusal page
            "shows something in Lean's notation that lean/ does not say, or \
             shows it twice";
        ]
      else []
