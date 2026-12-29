(* What each event of the record changes, which Lean states (lean/), as
   contract/ARCHIVIST.md shows it. A module of Lean's is read here as text, so
   nothing here needs Lean.

   - What the module of a kind of stream has after [mark], to its end, is a
     block of the page.
   - Each structure of such a module is a row of the page's types: its name,
     and its doc comment.
   - Each instance of Keyed is a row of the page's keys.
   - A paragraph of a doc comment that is something written, in backticks, a
     colon, and what that is, is a row of the page's: of what is done with a
     list, where it is written of `l`, and of the words, where not.

   The page has each block and each table as it is printed here, and no other
   block in Lean's notation. *)

open Lean_text
module R = Tables.Bus_registry

let protocol = "contract/ARCHIVIST.md"
let lists = "lean/Xynolog/Lists.lean"
let words = "lean/Xynolog/Words.lean"

(* The module of Lean's that says what each event of a kind of stream does. *)
let module_ kind =
  Printf.sprintf "lean/Xynolog/EventRules/%s.lean" (Lean_types.namespace kind)

let mark = "/-! ARCHIVIST.md shows what follows, as it is here. -/"
(* ── What a module says ──────────────────────────────────────────────── *)

let name = Re.(rep1 (alt [ alnum; char '_' ]))

let block (file, text) =
  let before = mark ^ "\n\n" in
  let shown =
    Re.(compile (seq [ str before; group (rep any); str "\n\nend Xynolog." ]))
  in
  match Re.exec_opt shown text with
  | Some found -> Ok (file, "```lean\n" ^ Re.Group.get found 1 ^ "\n```")
  | None -> Error [ refusal file (Printf.sprintf "has nothing after %S" mark) ]

(* [rows], when there is one for each line of [text] that begins with [line]. *)
let of_each line (file, text) rows =
  let lines = Re.(all (compile (seq [ bol; str line ])) text) in
  if List.compare_lengths lines rows = 0 then Ok rows
  else
    Error
      [
        refusal file
          (Printf.sprintf "has %d lines that begin %S, and %d are a row's"
             (List.length lines) line (List.length rows));
      ]

let types (file, text) =
  let structure = Re.(compile (seq [ bos; str "structure "; group name ])) in
  of_each "structure " (file, text)
    (List.filter_map
       (fun (said, after) ->
         Option.map
           (fun found ->
             [ code (Re.Group.get found 1); String.concat " " said ])
           (Re.exec_opt structure after))
       (comments text))

let keys (file, text) =
  let instance = "instance : Keyed " in
  let its_own = Re.str "some"
  and a_member =
    Re.(seq [ char '('; opt (str "some "); str "·."; group name; char ')' ])
  in
  of_each instance (file, text)
    (List.map
       (fun found ->
         [
           code (Re.Group.get found 1);
           Option.fold ~none:"the text itself" ~some:code
             (Re.Group.get_opt found 2);
         ])
       Re.(
         all
           (compile
              (seq
                 [
                   bol;
                   str instance;
                   group name;
                   str " String := ⟨";
                   alt [ its_own; a_member ];
                   str "⟩\n";
                 ]))
           text))

(* ── The page ────────────────────────────────────────────────────────── *)

(* Each part of the page that shows what lean/ says, under the repository's
   [root], by what it is. *)
let printed ~root (registry : R.t) =
  let ( let* ) = Result.bind in
  let each f files = Result.map List.concat (Spec.all (List.map f files)) in
  let read file = Result.map (fun text -> (file, text)) (read ~root file) in
  let* streams =
    Spec.all
      (List.map (fun kind -> read (module_ kind)) (Lean_types.kinds registry))
  in
  let* lists = read lists in
  let* words = read words in
  let* blocks = Spec.all (List.map block streams) in
  let* types = each types streams in
  let* keys = each keys (lists :: streams) in
  let operations, words =
    List.partition
      (fun (written, _) -> String.starts_with ~prefix:"l." written)
      (List.concat_map (fun (_, text) -> said text) (lists :: words :: streams))
  in
  let rows = List.map (fun (written, is) -> [ code written; is ]) in
  Ok
    (blocks
    @ [
        ("the types", table [ "Type"; "Is" ] types);
        ("the keys", table [ "Of a list of"; "The key is" ] keys);
        ("the operations", table [ "Written"; "Is" ] (rows operations));
        ("the words", table [ "Word"; "Is" ] (rows words));
      ])

(* contract/ARCHIVIST.md, under the repository's [root], shows each part as it
   is printed, and no other block in Lean's notation. *)
let contract ~root registry =
  match
    Result.bind (printed ~root registry) (fun printed ->
        Result.map (fun page -> (printed, page)) (read ~root protocol))
  with
  | Error refusals -> refusals
  | Ok (printed, page) ->
      let missing, rest =
        List.fold_left
          (fun (missing, page) (name, text) ->
            let shown = Re.compile (Re.str ("\n" ^ text ^ "\n")) in
            if Re.execp shown page then
              (missing, Re.replace_string ~all:false shown ~by:"\n" page)
            else
              ( refusal protocol
                  (Printf.sprintf "does not show %s as printed:\n%s" name text)
                :: missing,
                page ))
          ([], page) printed
      in
      List.rev missing
      @
      if Re.execp (Re.compile (Re.str "```lean")) rest then
        [
          refusal protocol
            "shows something in Lean's notation that lean/ does not say, or \
             shows it twice";
        ]
      else []
