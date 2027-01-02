(* What each event of the record changes, and what the Archivist accepts, which
   Lean states (lean/), as contract/ARCHIVIST.md shows them. A module of Lean's
   is read here as text, so nothing here needs Lean.

   - What a module has after each [mark], to the next or to its end, is a block
     of the page. A kind of stream has a module of what its events change, and
     one of what is accepted, where Lean says that of it.
   - Each structure of such a module is a row of the page's types: its name,
     and its doc comment.
   - Each instance of Keyed is a row of the page's keys.
   - A paragraph of a doc comment that is something written, in backticks, a
     colon, and what that is, is a row of the page's: of what is done with a
     list, where it is written of `l`, and of the words, where not. What is
     accepted has a table of its own.
   - A theorem whose doc comment begins in bold is a row of what is promised: of
     every log, or of what is accepted.
   - Each refusal of such a command, as definitions/ has it, is a row too.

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

(* The module that says which commands about it the Archivist records, and what
   more those are made of. *)
let accepts kind =
  Printf.sprintf "lean/Xynolog/Accepts/%s.lean" (Lean_types.namespace kind)

let transport = "lean/Xynolog/Transport.lean"

(* What is proved of what is accepted. *)
let proofs =
  [ "lean/Xynolog/Proofs/Accepts.lean"; "lean/Xynolog/Proofs/Made.lean" ]

(* What is proved of every log. *)
let of_every_log =
  List.map
    (Printf.sprintf "lean/Xynolog/Proofs/%s.lean")
    [
      "Numbers";
      "Resource";
      "Display";
      "AnchoredText";
      "Conversation";
      "Vocabulary";
      "Principal";
    ]

(* Every file of Lean's that is read here. *)
let files registry =
  (lists :: words :: transport :: proofs)
  @ of_every_log
  @ List.map module_ (Lean_types.kinds registry)
  @ List.map accepts Lean_types.asked_of

let mark = "/-! ARCHIVIST.md shows what follows, as it is here. -/"

(* ── What a module says ──────────────────────────────────────────────── *)

let name = Re.(rep1 (alt [ alnum; char '_' ]))

(* Each block of a module, by the first thing it says what is, and where. *)
let blocks (file, text) =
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
  match Re.split_delim (Re.compile (Re.str mark)) text with
  | _ :: (_ :: _ as marked)
    when List.for_all (fun text -> of_mark text <> None) marked ->
      Ok (List.filter_map of_mark marked)
  | _ -> Error [ refusal file (Printf.sprintf "has nothing after %S" mark) ]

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
  and a_member = Re.(seq [ str "(some ·."; group name; char ')' ]) in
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

(* Each refusal of a command about a stream of [kind]: as a rule writes it, the
   code it is answered with, and its message. *)
let refused ~schema_at registry messages kind =
  List.map
    (fun (refusal : Commands.M.refusals_item) ->
      [
        code
          (String.concat " "
             (("." ^ Lean_notation.camel refusal.name)
             :: Commands.filled refusal));
        Option.fold ~none:""
          ~some:(fun it -> code (Commands.M.command_error_code_value it))
          refusal.code;
        code
          (Re.replace
             (Re.compile Re.(seq [ char '{'; group name; char '}' ]))
             ~f:(fun hole -> "<" ^ Re.Group.get hole 1 ^ ">")
             refusal.message);
      ])
    (Commands.refusals messages (Commands.about ~schema_at registry kind))

(* ── The page ────────────────────────────────────────────────────────── *)

(* Each part of the page that shows what lean/ says, under the repository's
   [root], by what it is. *)
let printed ~root ~schema_at (registry : R.t) messages =
  let ( let* ) = Result.bind in
  let each f files = Result.map List.concat (Spec.all (List.map f files)) in
  let read file = Result.map (fun text -> (file, text)) (read ~root file) in
  let all files = Spec.all (List.map read files) in
  let* streams = all (List.map module_ (Lean_types.kinds registry)) in
  let* accepts = all (List.map accepts Lean_types.asked_of) in
  let* lists = read lists in
  let* words = read words in
  let* transport = read transport in
  let* of_every_log = all of_every_log in
  let* proofs = all proofs in
  let* blocks = each blocks (streams @ accepts) in
  let* state_types = each types streams in
  let* asked_types = each types (transport :: accepts) in
  let* keys = each keys ((lists :: streams) @ accepts) in
  let said files = List.concat_map (fun (_, text) -> said text) files in
  let operations, words =
    List.partition
      (fun (written, _) -> String.starts_with ~prefix:"l." written)
      (said (lists :: words :: streams))
  in
  let rows = List.map (fun (written, is) -> [ code written; is ]) in
  let promised files =
    table [ "What is so"; "Proved as" ] (List.concat_map promises files)
  in
  Ok
    (blocks
    @ [
        ("the types", table [ "Type"; "Is" ] state_types);
        ("the keys", table [ "Of a list of"; "The key is" ] keys);
        ("the operations", table [ "Written"; "Is" ] (rows operations));
        ("the words", table [ "Word"; "Is" ] (rows words));
        ("what is so of every log", promised of_every_log);
        ("the types of what is asked", table [ "Type"; "Is" ] asked_types);
        ( "the words of what is accepted",
          table [ "Word"; "Is" ] (rows (said accepts)) );
        ( "the refusals",
          table
            [ "Refusal"; "`code`"; "Message" ]
            (List.concat_map
               (refused ~schema_at registry messages)
               Lean_types.asked_of) );
        ("what is promised", promised proofs);
      ])

(* contract/ARCHIVIST.md, under the repository's [root], shows each part as it
   is printed, and no other block in Lean's notation. *)
let contract ~root ~schema_at registry messages =
  match
    Result.bind (printed ~root ~schema_at registry messages) (fun printed ->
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
