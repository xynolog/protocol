(* What each event of the record changes (archivist/event-rules.json): the
   rules printed, carried out, and held to the record.

   - Each recorded event of bus/registry.json has one rule, in the function of
     its own kind of stream, and no rule is of any other.
   - Each member a rule reads of an event is one the event's schema states, or
     its payload's. One within another is of a member that is always there, and
     one that may not be is read as `its`.
   - A change says what it has to and no more: how each is made, a key where a
     list has one. So does what a rule needs.
   - Each member a state begins with, a rule sets or a rule looks at is one
     that the type of what it is of has: the schemas of `types`, or the one a
     thing added names.

   And contract/ARCHIVIST.md, outside the model, shows them as [print] has
   them, and no other; and Lean is given each function so, in a module of
   lean/ named by its kind of stream. *)

module T = Tables.Archivist_event_rules
module R = Tables.Bus_registry

let file = "archivist/event-rules.json"
let protocol = "contract/ARCHIVIST.md"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

(* ── Printed, in Lean's notation ─────────────────────────────────────── *)

(* As many columns as a line of a rule is given, but for its indentation. *)
let width = 88

let literal : Yojson.Safe.t -> string = function
  | `String text
    when text <> ""
         && String.for_all
              (function 'a' .. 'z' | '-' -> true | _ -> false)
              text ->
      "." ^ Lean_notation.camel text
  | value -> Yojson.Safe.to_string value

let term (t : T.rule_term) =
  let of_ base =
    Option.fold ~none:base
      ~some:(fun member -> base ^ "." ^ Lean_notation.path member)
      t.member
  in
  let read =
    match t.reads with
    | Event -> of_ "e"
    | Payload -> of_ "p"
    | Added -> of_ "added"
    | Id -> "id"
    | Value -> Option.fold ~none:"" ~some:literal t.value
  in
  let read =
    Option.fold ~none:read
      ~some:(fun its ->
        Printf.sprintf "%s.map (·.%s)" read (Lean_notation.path its))
      t.its
  in
  match t.as_ with
  | None -> read
  | Some word -> Lean_notation.camel (T.rule_term_as_value word) ^ " " ^ read

(* A term where a function takes it. *)
let argument t =
  let text = term t in
  if String.contains text ' ' then "(" ^ text ^ ")" else text

let value_of (change : T.rule_change) print =
  Option.fold ~none:"" ~some:print change.value

let changed variable (change : T.rule_change) =
  let member = Lean_notation.path change.member in
  let was = variable ^ "." ^ member in
  let call name =
    Printf.sprintf "%s.%s %s" was name (value_of change argument)
  in
  member ^ " := "
  ^
  match change.how with
  | Becomes -> value_of change term
  | Counted -> was ^ " + 1"
  | Keep_first -> call "keepFirst"
  | Keep_last -> call "keepLast"
  | Append -> Printf.sprintf "%s ++ [%s]" was (value_of change term)
  | Remove -> (
      match change.by with
      | None -> call "remove"
      | Some by ->
          Printf.sprintf "%s.removeWhere (·.%s = %s)" was
            (Lean_notation.path by) (value_of change term))
  | Insert ->
      Printf.sprintf "%s.insert %s %s" was
        (Option.fold ~none:"" ~some:argument change.under)
        (value_of change argument)
  | Edit -> Printf.sprintf "orNone (edit %s %s)" was (value_of change argument)

let indented = List.map (fun line -> "  " ^ line)

(* [lines] with [after] at the end of the last. *)
let rec ended after = function
  | [] -> [ after ]
  | [ last ] -> [ last ^ after ]
  | line :: rest -> line :: ended after rest

(* [first] with [rest] on its line where that is one line and has room. *)
let joined first = function
  | [ one ] when String.length first + 1 + String.length one <= width ->
      [ first ^ " " ^ one ]
  | rest -> first :: indented rest

(* [pieces] on as few lines as have room, each after the first further in. *)
let filled = function
  | [] -> []
  | first :: rest ->
      let lines, last =
        List.fold_left
          (fun (lines, line) piece ->
            if String.length line + 1 + String.length piece <= width then
              (lines, line ^ " " ^ piece)
            else (line :: lines, "  " ^ piece))
          ([], first) rest
      in
      List.rev (last :: lines)

let braces opened = function
  | [ one ] when String.length opened + String.length one <= width - 3 ->
      [ Printf.sprintf "%s %s }" opened one ]
  | items -> opened :: ended " }" (indented items)

let rec updated ?(before = "") variable (steps : T.rule_step list) =
  braces
    (Printf.sprintf "%s{ %s with" before variable)
    (List.concat_map (step variable) steps)

and step variable (s : T.rule_step) =
  match s.within with
  | None | Some [] -> List.map (changed variable) s.set
  | Some (at :: deeper) ->
      let list = Lean_notation.path at.list in
      let chosen =
        match (at.key, at.where) with
        | Some key, _ -> "change " ^ argument key
        | None, Some where ->
            let member = "·." ^ Lean_notation.path where.member in
            if where.as_place = None then
              Printf.sprintf "changeWhere (%s = %s)" member (term where.is)
            else
              Printf.sprintf "changeWhere (place %s = place %s)" member
                (argument where.is)
        | None, None -> "map"
      in
      let of_each =
        Printf.sprintf "%s.%s.%s fun %s =>" variable list chosen at.each
      and each =
        updated at.each
          [ { s with within = (if deeper = [] then None else Some deeper) } ]
      in
      let on_a_line = Printf.sprintf "%s := %s" list of_each in
      if String.length on_a_line <= width then joined on_a_line each
      else (list ^ " :=") :: indented (joined of_each each)

let members =
  List.map (fun (m : T.rule_member) ->
      Lean_notation.path m.member ^ " := " ^ term m.value)

let need variable (n : T.rule_need) =
  let rec within variable = function
    | [] -> ([], variable)
    | (at : T.rule_need_within_item) :: deeper ->
        let chosen =
          Option.fold ~none:"any"
            ~some:(fun key -> "has " ^ argument key)
            at.key
        in
        let opened =
          Printf.sprintf "%s.%s.%s fun %s =>" variable
            (Lean_notation.path at.list)
            chosen at.each
        in
        let rest, last = within at.each deeper in
        (opened :: rest, last)
  in
  let opened, last = within variable (Option.value ~default:[] n.within) in
  let member = last ^ "." ^ Lean_notation.path n.member in
  let member =
    Option.fold ~none:member
      ~some:(fun its ->
        Printf.sprintf "(%s.flatMap (·.%s))" member (Lean_notation.path its))
      n.its
  in
  let value print = Option.fold ~none:"" ~some:print n.value in
  let said =
    match n.how with
    | Is -> member ^ " = " ^ value term
    | Is_absent -> member ^ " = none"
    | Has -> member ^ ".has " ^ value argument
    | Has_none -> member ^ ".hasNone " ^ value argument
    | Takes -> member ^ ".takes " ^ value argument
  in
  match opened @ [ said ^ ")" ] with
  | first :: rest -> filled (("guard (" ^ first) :: rest)
  | [] -> []

(* Whether an event may not fit the state it comes to, by a rule of [f]. *)
let may_refuse (f : T.functions_item) =
  List.exists (fun (rule : T.rules_item) -> rule.needs <> None) f.rules

let rule_lines ~may_refuse variable (rule : T.rules_item) =
  let needs = Option.value ~default:[] rule.needs in
  let added =
    match rule.added with
    | None -> []
    | Some { from; type_; with_ } ->
        let typed = Option.fold ~none:"" ~some:(fun name -> " : " ^ name) type_
        and opened =
          Option.fold ~none:"{"
            ~some:(fun from ->
              Printf.sprintf "{ p.%s with" (Lean_notation.path from))
            from
        in
        braces (Printf.sprintf "let added%s := %s" typed opened) (members with_)
  in
  let before = if may_refuse then "some " else "" in
  let became = function
    | [] -> [ before ^ variable ]
    | steps -> updated ~before variable steps
  in
  let body =
    List.concat_map (need variable) needs
    @ added
    @
    match rule.when_ with
    | None -> became rule.steps
    | Some { member; is } ->
        Printf.sprintf "if added.%s = %s"
          (Lean_notation.path member)
          (literal (`String is))
        :: (joined "then" (became rule.steps)
           @ joined "else" (became (Option.value ~default:[] rule.otherwise)))
  in
  let reads_payload =
    let read = Re.compile Re.(seq [ bow; str "p." ]) in
    List.exists (Re.execp read) body
  in
  let arms =
    List.map
      (fun event ->
        Printf.sprintf "| .%s %s"
          (Lean_notation.camel event)
          (if reads_payload then "p" else "_"))
      rule.events
  in
  joined
    (String.concat "\n  " arms ^ if needs = [] then " =>" else " => do")
    body

let fenced lines = String.concat "\n" (("```lean" :: lines) @ [ "```" ])

(* A function, and beside it what a whole log adds up to by it. *)
let lines (f : T.functions_item) =
  let v = f.variable in
  let every =
    match f.every with
    | [] -> []
    | steps -> (
        match updated v steps with
        | first :: rest -> ("let " ^ v ^ " := " ^ first) :: rest
        | [] -> [])
  in
  let after = if f.shows_text = None then "" else "showText <| " in
  let may_refuse = may_refuse f in
  let comes_to = if may_refuse then "Option " ^ f.state else f.state
  and fold = if may_refuse then "foldlM" else "foldl" in
  let takes_id =
    List.exists (fun (m : T.rule_member) -> m.value.reads = T.Id) f.begins
  in
  [
    Printf.sprintf "def %s (%s : %s) (e : Event) : %s :=" f.name v f.state
      comes_to;
  ]
  @ indented
      (every
      @ (after ^ "match e.payload with")
        :: List.concat_map (rule_lines ~may_refuse v) f.rules)
  @ [
      "";
      Printf.sprintf "def %s %s(log : List Event) : %s :=" f.log
        (if takes_id then "(id : String) " else "")
        comes_to;
    ]
  @ indented
      (braces (Printf.sprintf "log.%s %s {" fold f.name) (members f.begins))

let print f = fenced (lines f)

let table headings rows =
  let row cells = "| " ^ String.concat " | " cells ^ " |" in
  String.concat "\n"
    (row headings
    :: ("|" ^ String.concat "|" (List.map (fun _ -> "---") headings) ^ "|")
    :: List.map row rows)

let code text = "`" ^ text ^ "`"

let print_types (rules : T.t) =
  table [ "Type"; "Is" ]
    (List.map
       (fun (t : T.types_item) ->
         let without =
           Option.fold ~none:""
             ~some:(fun names ->
               " without " ^ String.concat " and " (List.map code names))
             t.without
         and holds =
           Option.fold ~none:""
             ~some:(fun lists ->
               ", with "
               ^ String.concat " and "
                   (List.map
                      (fun (l : T.holds_item) ->
                        Printf.sprintf "%s, a list of %s" (code l.member)
                          (code l.list_of))
                      lists))
             t.holds
         in
         [
           code t.name;
           String.concat " and " (List.map code t.is) ^ without ^ holds;
         ])
       rules.types)

let print_lists (rules : T.t) =
  table
    [ "List"; "Its key"; "Its order" ]
    (List.concat_map
       (fun (f : T.functions_item) ->
         List.map
           (fun (l : T.lists_item) ->
             [
               code (f.variable ^ "." ^ l.list);
               Option.fold ~none:"the text itself" ~some:code l.key;
               (if l.in_dictionary_order = None then "as added"
                else "dictionary order of the keys");
             ])
           f.lists)
       rules.functions)

let print_operations (rules : T.t) =
  table [ "Written"; "Is" ]
    (List.map
       (fun (o : T.operations_item) -> [ code o.written; o.does ])
       rules.operations)

let print_words (rules : T.t) =
  table [ "Word"; "Is" ]
    (List.map
       (fun (w : T.words_item) -> [ code w.written; w.means ])
       rules.words)

(* Everything the page shows of the rules, by what it is. *)
let printed (rules : T.t) =
  List.map (fun (f : T.functions_item) -> (f.name, print f)) rules.functions
  @ [
      ("the types", print_types rules);
      ("the lists", print_lists rules);
      ("the operations", print_operations rules);
      ("the words", print_words rules);
    ]

(* contract/ARCHIVIST.md, under the repository's [root], shows each part of
   [rules] as it is printed, and no other block in Lean's notation. *)
let contract ~root (rules : T.t) =
  let refuse message = { Decode.file = protocol; pointer = ""; message } in
  let path = Filename.concat root protocol in
  if not (Sys.file_exists path) then [ refuse "is missing" ]
  else
    let page = In_channel.with_open_bin path In_channel.input_all in
    let missing, rest =
      List.fold_left
        (fun (missing, page) (name, text) ->
          let shown = Re.compile (Re.str ("\n" ^ text ^ "\n")) in
          if Re.execp shown page then
            (missing, Re.replace_string ~all:false shown ~by:"\n" page)
          else
            ( refuse
                (Printf.sprintf "does not show %s as printed:\n%s" name text)
              :: missing,
              page ))
        ([], page) (printed rules)
    in
    let other = Re.compile (Re.str "```lean") in
    List.rev missing
    @
    if Re.execp other rest then
      [
        refuse
          "shows a rule in Lean's notation that is not printed from \
           archivist/event-rules.json, or shows one twice";
      ]
    else []

(* The module that gives Lean [f], by the kind of stream it is of. *)
let lean_module (f : T.functions_item) =
  Printf.sprintf "lean/Xynolog/EventRules/%s.lean"
    (String.capitalize_ascii (T.bus_registry_kind_value f.stream))

(* Lean is given each function of [rules] as it is printed. *)
let lean ~root (rules : T.t) =
  List.filter_map
    (fun (f : T.functions_item) ->
      let file = lean_module f in
      let refuse message = Some { Decode.file; pointer = ""; message } in
      let path = Filename.concat root file in
      let text = String.concat "\n" (lines f) in
      if not (Sys.file_exists path) then refuse "is missing"
      else if
        Re.execp
          (Re.compile (Re.str ("\n" ^ text ^ "\n")))
          (In_channel.with_open_bin path In_channel.input_all)
      then None
      else
        refuse
          (Printf.sprintf "does not give Lean %s as printed:\n%s" f.name text))
    rules.functions

(* ── Carried out ─────────────────────────────────────────────────────── *)

type reading = {
  id : string;
  event : Yojson.Safe.t;
  added : Yojson.Safe.t option;
}

let segments = String.split_on_char '.'

let rec at path (json : Yojson.Safe.t) =
  match (path, json) with
  | [], `Null -> None
  | [], json -> Some json
  | member :: rest, `Assoc members ->
      Option.bind (List.assoc_opt member members) (at rest)
  | _ :: _, _ -> None

let member path json = at (segments path) json

(* [json] with what is at [path] as [f] has it: absent where [f] has none. *)
let rec with_at path f (json : Yojson.Safe.t) : Yojson.Safe.t =
  match (path, json) with
  | [], _ -> json
  | [ name ], `Assoc members -> (
      let was = List.assoc_opt name members in
      match (f was, was) with
      | None, _ -> `Assoc (List.remove_assoc name members)
      | Some value, None -> `Assoc (members @ [ (name, value) ])
      | Some value, Some _ ->
          `Assoc
            (List.map
               (fun (n, held) -> (n, if n = name then value else held))
               members))
  | name :: rest, `Assoc members ->
      let within =
        Option.value ~default:(`Assoc []) (List.assoc_opt name members)
      in
      with_at [ name ] (fun _ -> Some (with_at rest f within)) json
  | _ :: _, _ ->
      invalid_arg (String.concat "." path ^ " is in no object of the state")

let items = function Some (`List items) -> items | _ -> []

(* What kind of principal a DID names: principals/kind-cases.json. *)
let agent did : Yojson.Safe.t =
  let rec kind = function
    | [] | [ _ ] -> None
    | name :: (_ :: _ as rest) -> (
        match kind rest with
        | Some found -> Some found
        | None when name = "users" || name = "agents" -> Some name
        | None -> None)
  in
  let type_ =
    if kind (String.split_on_char ':' did) = Some "agents" then "Software"
    else "Person"
  in
  `Assoc [ ("@type", `String type_); ("@id", `String did) ]

(* The one URI of the place a storage URI is of. *)
let place uri =
  if String.starts_with ~prefix:"file://" uri then
    let path = String.sub uri 7 (String.length uri - 7) in
    let parts =
      List.filter
        (fun part -> part <> "" && part <> ".")
        (String.split_on_char '/' path)
    in
    Some ("file://" ^ String.concat "/" parts)
  else None

let same_item asked item =
  let equal name = member name asked = member name item in
  let identity =
    if member "type" asked = Some (`String "SpecificResource") then "source"
    else "value"
  in
  equal "type"
  && member identity item <> None
  && equal identity
  && (member "purpose" asked = None || equal "purpose")

let edit (body : Yojson.Safe.t option) operations : Yojson.Safe.t =
  let is_link item = member "type" item = Some (`String "SpecificResource") in
  (* [f] of the first that is [chosen], where any is. *)
  let rec first chosen f = function
    | [] -> []
    | item :: rest when chosen item -> f item @ rest
    | item :: rest -> item :: first chosen f rest
  in
  let one body operation =
    let part name = Option.value ~default:`Null (member name operation) in
    match member "op" operation with
    | Some (`String "add") ->
        let item = part "item" in
        if List.exists (same_item item) body then body
        else if is_link item && List.exists is_link body then
          first is_link (fun _ -> [ item ]) body
        else body @ [ item ]
    | Some (`String "remove") ->
        first (same_item (part "item")) (fun _ -> []) body
    | Some (`String "replace") ->
        first (same_item (part "oldItem")) (fun _ -> [ part "newItem" ]) body
    | _ -> invalid_arg "it is no body operation"
  in
  let body =
    match body with
    | None -> []
    | Some (`List items) -> items
    | Some it -> [ it ]
  in
  `List (List.fold_left one body operations)

let or_none = function Some (`List []) -> None | value -> value

let show_text state =
  let is rel item = member "rel" item = Some (`String rel) in
  with_at
    (segments "resource.representations")
    (Option.map (fun was ->
         let kept =
           List.filter
             (fun item -> not (is "anchored-text" item))
             (items (Some was))
         in
         let shown =
           match List.find_opt (is "display") kept with
           | None -> []
           | Some display ->
               List.filter
                 (fun text ->
                   member "contentChecksum" text = member "checksum" display)
                 (items (member "texts" state))
         in
         `List (kept @ shown)))
    state

(* Dictionary order, of ASCII: by the letters, whatever their case, and then a
   small letter before its capital. The compiler has no Unicode tables, so it
   orders no other text. *)
let dictionary a b =
  if not (String.for_all Char.Ascii.is_valid (a ^ b)) then
    invalid_arg "the compiler puts only ASCII in dictionary order";
  match compare (String.lowercase_ascii a) (String.lowercase_ascii b) with
  | 0 -> compare b a
  | order -> order

let read (r : reading) (t : T.rule_term) =
  let of_ json =
    match t.member with None -> Some json | Some path -> member path json
  in
  let read =
    match t.reads with
    | Event -> of_ r.event
    | Payload -> Option.bind (member "payload" r.event) of_
    | Added -> Option.bind r.added of_
    | Id -> Some (`String r.id)
    | Value -> t.value
  in
  let read =
    match t.its with None -> read | Some its -> Option.bind read (member its)
  in
  match (t.as_, read) with
  | None, _ -> read
  | Some Or_empty, None -> Some (`List [])
  | Some Or_empty, Some _ -> read
  | Some Or_none, _ -> or_none read
  | Some Agent, Some (`String did) -> Some (agent did)
  | Some Agent, _ -> None

(* The list of [lists] at [path], and the key of a thing in it. *)
let keyed (lists : T.lists_item list) path =
  match List.find_opt (fun (l : T.lists_item) -> l.list = path) lists with
  | Some ({ key = None; _ } as listed) -> (listed, fun item -> Some item)
  | Some ({ key = Some key; _ } as listed) -> (listed, member key)
  | None -> invalid_arg (path ^ " is a list with no key")

let ordered (listed : T.lists_item) key things =
  if listed.in_dictionary_order = None then things
  else
    let text item =
      match key item with
      | Some (`String text) -> text
      | _ -> invalid_arg (listed.list ^ " is in the order of what is no text")
    in
    List.stable_sort (fun a b -> dictionary (text a) (text b)) things

let make_change lists reading prefix json (c : T.rule_change) =
  let value = Option.bind c.value (read reading) in
  let list_path = String.concat "." (prefix @ [ c.member ]) in
  let of_list f was =
    let listed, key = keyed lists list_path in
    Some (`List (ordered listed key (f key (items was))))
  in
  let keeping replace key things =
    match value with
    | None -> things
    | Some added -> (
        match key added with
        | None -> things
        | Some _ as its when List.exists (fun held -> key held = its) things ->
            if replace then
              List.map
                (fun held -> if key held = its then added else held)
                things
            else things
        | Some _ -> things @ [ added ])
  in
  let f was =
    match c.how with
    | Becomes -> value
    | Counted -> (
        match was with
        | Some (`Int n) -> Some (`Int (n + 1))
        | _ -> invalid_arg (c.member ^ " is counted, and is no number"))
    | Keep_first -> of_list (keeping false) was
    | Keep_last -> of_list (keeping true) was
    | Append -> Some (`List (items was @ Option.to_list value))
    | Remove ->
        let key =
          match c.by with
          | Some by -> member by
          | None -> snd (keyed lists list_path)
        in
        let stays held = value = None || key held <> value in
        Some (`List (List.filter stays (items was)))
    | Insert -> (
        match (was, Option.bind c.under (read reading), value) with
        | Some (`Assoc held), Some (`String under), Some value ->
            Some
              (`Assoc
                 (List.sort
                    (fun (a, _) (b, _) -> compare a b)
                    ((under, value) :: List.remove_assoc under held)))
        | _ -> invalid_arg (c.member ^ " takes nothing under a key"))
    | Edit -> or_none (Some (edit was (items value)))
  in
  with_at (segments c.member) f json

let rec take_step lists reading prefix json (s : T.rule_step) =
  match s.within with
  | None | Some [] ->
      List.fold_left (make_change lists reading prefix) json s.set
  | Some (within :: deeper) ->
      let prefix = prefix @ [ within.list ] in
      let chosen =
        match (within.key, within.where) with
        | Some key, _ -> (
            let _, key_of = keyed lists (String.concat "." prefix) in
            match read reading key with
            | None -> fun _ -> false
            | key -> fun item -> key_of item = key)
        | None, Some where -> (
            let as_said = function
              | Some (`String uri) when where.as_place <> None ->
                  Option.map (fun place -> `String place) (place uri)
              | value -> value
            in
            match as_said (read reading where.is) with
            | None -> fun _ -> false
            | is -> fun item -> as_said (member where.member item) = is)
        | None, None -> fun _ -> true
      in
      with_at (segments within.list)
        (function
          | Some (`List things) ->
              Some
                (`List
                   (List.map
                      (fun item ->
                        if chosen item then
                          take_step lists reading prefix item
                            {
                              s with
                              within =
                                (if deeper = [] then None else Some deeper);
                            }
                        else item)
                      things))
          | other -> other)
        json

let put_together reading base (with_ : T.rule_member list) =
  List.fold_left
    (fun made (m : T.rule_member) ->
      with_at (segments m.member) (fun _ -> read reading m.value) made)
    base with_

(* Whether what [need] says is so of [state]. *)
let is_so lists reading state (need : T.rule_need) =
  let value = Option.bind need.value (read reading) in
  (* The keys of [things], of the list at [path]. *)
  let keys path things =
    let _, key = keyed lists (String.concat "." path) in
    List.filter_map key things
  in
  let rec within path json = function
    | (at : T.rule_need_within_item) :: deeper -> (
        let path = path @ [ at.list ] in
        let things = items (member at.list json) in
        let any = List.exists (fun thing -> within path thing deeper) in
        match at.key with
        | None -> any things
        | Some key -> (
            let _, key_of = keyed lists (String.concat "." path) in
            match read reading key with
            | None -> true
            | key -> any (List.filter (fun thing -> key_of thing = key) things))
        )
    | [] -> (
        let its = member need.member json in
        let path = path @ [ need.member ] in
        match (need.how, value) with
        | Is, _ -> its = value
        | Is_absent, _ -> its = None
        | (Has | Has_none), None -> true
        | Has, Some key -> List.mem key (keys path (items its))
        | Has_none, Some key -> not (List.mem key (keys path (items its)))
        | Takes, _ ->
            let path = path @ Option.to_list need.its in
            let own =
              match need.its with
              | None -> items its
              | Some list ->
                  List.concat_map
                    (fun thing -> items (member list thing))
                    (items its)
            in
            let keys = keys path (own @ items value) in
            List.length (List.sort_uniq compare keys) = List.length keys)
  in
  within [] state (Option.value ~default:[] need.within)

(* The state of [f] after [event], from [state]: none, where the event does not
   fit. *)
let change (f : T.functions_item) ~id state event =
  let type_ =
    match member "type" event with Some (`String t) -> t | _ -> "none"
  in
  match
    List.find_opt (fun (r : T.rules_item) -> List.mem type_ r.events) f.rules
  with
  | None -> invalid_arg (Printf.sprintf "%s has no rule for %s" f.name type_)
  | Some rule
    when not
           (List.for_all
              (is_so f.lists { id; event; added = None } state)
              (Option.value ~default:[] rule.needs)) ->
      None
  | Some rule ->
      let reading = { id; event; added = None } in
      let added =
        Option.map
          (fun ({ from; with_; type_ = _ } : T.added) ->
            let base =
              match from with
              | None -> `Assoc []
              | Some from ->
                  Option.value ~default:(`Assoc [])
                    (member ("payload." ^ from) event)
            in
            put_together reading base with_)
          rule.added
      in
      let reading = { reading with added } in
      let steps =
        match rule.when_ with
        | Some { member = name; is }
          when Option.bind added (member name) <> Some (`String is) ->
            Option.value ~default:[] rule.otherwise
        | _ -> rule.steps
      in
      let state =
        List.fold_left (take_step f.lists reading []) state (f.every @ steps)
      in
      Some (if f.shows_text = None then state else show_text state)

let begin_ (f : T.functions_item) ~id =
  put_together { id; event = `Null; added = None } (`Assoc []) f.begins

(* What the events of [log], one stream's in their order, add up to by [f]:
   nothing, where one does not fit those before it. *)
let state (f : T.functions_item) ~id log =
  List.fold_left
    (fun state event ->
      Option.bind state (fun state -> change f ~id state event))
    (Some (begin_ f ~id))
    log

let of_stream (rules : T.t) stream =
  List.find (fun (f : T.functions_item) -> f.stream = stream) rules.functions

(* ── Held to the record ──────────────────────────────────────────────── *)

(* What a thing is: one of `types`, or a schema, in the file it is of. *)
type shape = Named of T.types_item | Schema of string * Yojson.Safe.t

(* What a member is: a thing, or a list of them. *)
type held = One of shape | Each of shape

let refusals ~ids ~(read_json : string -> Yojson.Safe.t option) (registry : R.t)
    (rules : T.t) =
  let found = ref [] in
  let refuse pointer fmt =
    Printf.ksprintf
      (fun message -> found := { Decode.file; pointer; message } :: !found)
      fmt
  in
  let component name = Places.components ^ name ^ ".json" in
  (* The schema at [schema] of [source], with what it refers to in its place. *)
  let rec followed source (schema : Yojson.Safe.t) =
    match Decode.at_pointer "/$ref" schema with
    | Some (`String target) ->
        let source, pointer =
          Decode.resolve ids { target; file = source; pointer = "" }
        in
        Option.bind (read_json source) (fun json ->
            Option.bind (Decode.at_pointer pointer json) (followed source))
    | _ -> Some (source, schema)
  in
  (* The schema of the member [name] of a value of [schema], and whether it is
     always there. *)
  let stated (source, schema) name =
    Option.bind (followed source schema) (fun (source, schema) ->
        Option.map
          (fun its ->
            let required =
              match Decode.at_pointer "/required" schema with
              | Some (`List names) -> List.mem (`String name) names
              | _ -> false
            in
            ((source, its), required))
          (Decode.at_pointer ("/properties" / name) schema))
  in
  let of_component name =
    Option.map
      (fun json -> Schema (component name, json))
      (read_json (component name))
  in
  let of_type name =
    match
      List.find_opt (fun (t : T.types_item) -> t.name = name) rules.types
    with
    | Some type_ -> Some (Named type_)
    | None -> of_component name
  in
  (* The member [name] of a thing that is [shape]. *)
  let rec its_member shape name =
    match shape with
    | Named t -> (
        let own =
          List.find_opt
            (fun (l : T.holds_item) -> l.member = name)
            (Option.value ~default:[] t.holds)
        in
        match own with
        | Some list ->
            Option.map (fun shape -> Each shape) (of_type list.list_of)
        | None when List.mem name (Option.value ~default:[] t.without) -> None
        | None ->
            List.find_map
              (fun schema ->
                Option.bind (of_component schema) (fun shape ->
                    its_member shape name))
              t.is)
    | Schema (source, schema) ->
        Option.map
          (fun ((source, its), _) -> One (Schema (source, its)))
          (stated (source, schema) name)
  in
  (* What each thing of a member is, where that is a list or may be one. *)
  let each_of = function
    | Each shape -> Some shape
    | One (Named _) -> None
    | One (Schema (source, schema)) ->
        Option.bind (followed source schema) (fun (source, schema) ->
            let items = Decode.at_pointer "/items" in
            let found =
              match (items schema, Decode.at_pointer "/oneOf" schema) with
              | None, Some (`List ways) -> List.find_map items ways
              | found, _ -> found
            in
            Option.map (fun its -> Schema (source, its)) found)
  in
  (* What is at [path] of a thing that is [shape]: through the things of each
     list on the way, where [through_lists]. *)
  let rec reached ?(through_lists = false) shape = function
    | [] -> None
    | [ name ] -> its_member shape name
    | name :: rest ->
        Option.bind (its_member shape name) (fun held ->
            let within =
              match (held, each_of held) with
              | _, Some thing when through_lists -> Some thing
              | One shape, _ -> Some shape
              | Each _, _ -> None
            in
            Option.bind within (fun shape -> reached ~through_lists shape rest))
  in
  (* The thing [what], of [shape], has the member [path]. Where it is not known
     what the thing is, that is refused elsewhere. *)
  let has pointer verb ~what shape path =
    match shape with
    | Some shape when reached shape (segments path) = None ->
        refuse pointer "%s %s, which %s has not" verb path what
    | _ -> ()
  in
  (* What [reads] finds in the schema [name], which there must be. *)
  let of_schema pointer name reads =
    let source = component name in
    match read_json source with
    | Some json -> reads (source, json)
    | None -> refuse pointer "reads a %s, which no schema states" name
  in
  let stored =
    List.filter_map
      (function
        | R.Stored_event { event; payload; stream; _ } ->
            Some (event, payload, R.kind_value stream.kind)
        | _ -> None)
      registry.channels
  in
  (* That each of [path], from [schema], is stated, and but for the last is
     always there. *)
  let read pointer what schema path =
    let rec go schema = function
      | [] -> Some (schema, true)
      | name :: rest -> (
          match stated schema name with
          | None ->
              refuse pointer "reads %s, which %s has not" path what;
              None
          | Some (_, false) when rest <> [] ->
              refuse pointer
                "reads %s, and %s may be absent from %s: what is within it is \
                 its `its`"
                path name what;
              None
          | Some (within, required) ->
              if rest = [] then Some (within, required) else go within rest)
    in
    go schema (segments path)
  in
  let term pointer payloads ~adds (t : T.rule_term) =
    let reads what schema =
      Option.iter
        (fun path ->
          match read pointer what schema path with
          | None -> ()
          | Some (within, required) -> (
              match t.its with
              | None -> ()
              | Some its ->
                  if required then
                    refuse pointer
                      "%s is always there: what is within it is no `its`" path;
                  ignore (read pointer what within its)))
        t.member
    in
    (match t.reads with
    | Event -> of_schema pointer "StoredEventResponse" (reads "an event")
    | Payload ->
        List.iter
          (fun (event, name) ->
            of_schema pointer name (reads ("the payload of " ^ event)))
          payloads
    | Added ->
        if not adds then refuse pointer "reads what is added, and nothing is"
    | Id -> ()
    | Value ->
        if t.value = None then refuse pointer "is a value, and states none");
    if t.reads <> Value && t.value <> None then
      refuse pointer "states a value, and is read from elsewhere"
  in
  let change pointer keys payloads ~adds ~what shape (c : T.rule_change) =
    has pointer "sets" ~what shape c.member;
    let says what stated wanted =
      if stated && not wanted then
        refuse pointer "says %s, which %s does not take" what
          (T.rule_change_how_value c.how)
      else if wanted && not stated then
        refuse pointer "does not say %s, which %s takes" what
          (T.rule_change_how_value c.how)
    in
    says "a value" (c.value <> None) (c.how <> Counted);
    says "what it is under" (c.under <> None) (c.how = Insert);
    if c.by <> None && c.how <> Remove then says "by what" true false;
    let has_a_key = List.mem_assoc c.member keys in
    (match c.how with
    | (Keep_first | Keep_last) when not has_a_key ->
        refuse pointer "keeps one of a key in %s, a list with none" c.member
    | Remove when c.by = None && not has_a_key ->
        refuse pointer "removes by the key of %s, a list with none" c.member
    | _ -> ());
    Option.iter (term (pointer / "value") payloads ~adds) c.value;
    Option.iter (term (pointer / "under") payloads ~adds) c.under
  in
  (* The keys of the lists within a thing of the list at [prefix], each by its
     path from there. *)
  let keys_within prefix =
    List.filter_map (fun (path, key) ->
        if String.starts_with ~prefix path then
          let n = String.length prefix in
          Some (String.sub path n (String.length path - n), key)
        else None)
  in
  (* What each thing is of the list [list] of the thing [what], of [shape]. *)
  let things pointer verb ~what shape list =
    has pointer verb ~what shape list;
    Option.bind shape (fun shape ->
        Option.bind
          (reached shape (segments list))
          (fun held ->
            let each = each_of held in
            if each = None then
              refuse pointer "%s %s of %s, which is no list" verb list what;
            each))
  in
  let in_a list = "a thing of " ^ list in
  let steps pointer keys payloads ~adds ~what shape steps =
    List.iteri
      (fun i (s : T.rule_step) ->
        let pointer = pointer / string_of_int i in
        let prefix, what, shape =
          List.fold_left
            (fun (prefix, what, shape) (w : T.rule_within) ->
              let pointer = pointer / "within" in
              let path = prefix ^ w.list in
              let shape = things pointer "changes things in" ~what shape w.list
              and what = in_a path in
              if w.key <> None && w.where <> None then
                refuse pointer "chooses in %s by a key and by a member" path;
              if w.key <> None && not (List.mem_assoc path keys) then
                refuse pointer "chooses by the key of %s, a list with none" path;
              Option.iter (term pointer payloads ~adds) w.key;
              Option.iter
                (fun (where : T.rule_within_where) ->
                  has pointer "chooses by" ~what shape where.member;
                  term pointer payloads ~adds where.is)
                w.where;
              (path ^ ".", what, shape))
            ("", what, shape)
            (Option.value ~default:[] s.within)
        in
        let keys = keys_within prefix keys in
        List.iteri
          (fun j ->
            change
              (pointer / "set" / string_of_int j)
              keys payloads ~adds ~what shape)
          s.set)
      steps
  in
  let need pointer keys payloads ~what shape (n : T.rule_need) =
    let how = T.rule_need_how_value n.how in
    let prefix, what, shape =
      List.fold_left
        (fun (prefix, what, shape) (w : T.rule_need_within_item) ->
          let path = prefix ^ w.list in
          let shape = things pointer "looks in" ~what shape w.list in
          if w.key <> None && not (List.mem_assoc path keys) then
            refuse pointer "looks by the key of %s, a list with none" path;
          Option.iter (term pointer payloads ~adds:false) w.key;
          (path ^ ".", in_a path, shape))
        ("", what, shape)
        (Option.value ~default:[] n.within)
    in
    has pointer "looks at" ~what shape n.member;
    let list = prefix ^ String.concat "." (n.member :: Option.to_list n.its) in
    Option.iter
      (fun its ->
        has pointer "looks at"
          ~what:(in_a (prefix ^ n.member))
          (things pointer "looks in" ~what shape n.member)
          its;
        if n.how <> Takes then
          refuse pointer "says `its`, which %s does not take" how)
      n.its;
    (match n.how with
    | Has | Has_none | Takes ->
        if not (List.mem_assoc list keys) then
          refuse pointer "looks for a key in %s, a list with none" list
    | Is | Is_absent -> ());
    if n.how = Is_absent && n.value <> None then
      refuse pointer "says a value, which %s does not take" how
    else if n.how <> Is_absent && n.value = None then
      refuse pointer "does not say a value, which %s takes" how;
    Option.iter (term (pointer / "value") payloads ~adds:false) n.value
  in
  List.iteri
    (fun i (t : T.types_item) ->
      let pointer = "" / "types" / string_of_int i in
      if of_component t.name <> None then
        refuse (pointer / "name") "%s is what a schema is called" t.name;
      List.iter
        (fun schema ->
          if of_component schema = None then
            refuse (pointer / "is") "%s is no schema" schema)
        t.is;
      let theirs name =
        List.exists
          (fun schema ->
            Option.bind (of_component schema) (fun shape ->
                its_member shape name)
            <> None)
          t.is
      in
      List.iter
        (fun name ->
          if not (theirs name) then
            refuse (pointer / "without") "none of its schemas has %s" name)
        (Option.value ~default:[] t.without);
      List.iter
        (fun (l : T.holds_item) ->
          if of_type l.list_of = None then
            refuse (pointer / "holds") "%s is no schema, and none of `types`"
              l.list_of)
        (Option.value ~default:[] t.holds))
    rules.types;
  List.iteri
    (fun i (f : T.functions_item) ->
      let pointer = "" / "functions" / string_of_int i in
      let keys = List.map (fun (l : T.lists_item) -> (l.list, l.key)) f.lists in
      let stream = T.bus_registry_kind_value f.stream in
      let what = "a " ^ f.state in
      let state =
        match
          List.find_opt (fun (t : T.types_item) -> t.name = f.state) rules.types
        with
        | Some type_ -> Some (Named type_)
        | None ->
            refuse (pointer / "state") "%s is none of `types`" f.state;
            None
      in
      List.iter
        (fun (m : T.rule_member) ->
          has (pointer / "begins") "sets" ~what state m.member)
        f.begins;
      List.iteri
        (fun j (l : T.lists_item) ->
          let pointer = pointer / "lists" / string_of_int j in
          let each =
            Option.bind state (fun state ->
                Option.bind
                  (reached ~through_lists:true state (segments l.list))
                  each_of)
          in
          if state <> None && each = None then
            refuse pointer "%s is no list of %s" l.list what;
          Option.iter
            (has pointer "tells apart by" ~what:(in_a l.list) each)
            l.key)
        f.lists;
      steps (pointer / "every") keys [] ~adds:false ~what state f.every;
      List.iteri
        (fun j (rule : T.rules_item) ->
          let pointer = pointer / "rules" / string_of_int j in
          let payloads =
            List.filter_map
              (fun event ->
                match
                  List.find_opt (fun (name, _, _) -> name = event) stored
                with
                | Some (_, payload, kind) when kind = stream ->
                    Some (event, payload)
                | Some (_, _, kind) ->
                    refuse (pointer / "events")
                      "%s is an event of a %s's stream, and %s is of a %s's"
                      event kind f.name stream;
                    None
                | None ->
                    refuse (pointer / "events") "%s is no recorded event" event;
                    None)
              rule.events
          in
          let adds = rule.added <> None in
          List.iteri
            (fun k ->
              need
                (pointer / "needs" / string_of_int k)
                keys payloads ~what state)
            (Option.value ~default:[] rule.needs);
          Option.iter
            (fun ({ from; type_; with_ } : T.added) ->
              let pointer = pointer / "added" in
              let what, shape =
                match (from, type_) with
                | Some from, None ->
                    ( "the " ^ from ^ " of the payload",
                      List.find_map
                        (fun (_, payload) ->
                          Option.bind (of_component payload) (fun shape ->
                              match reached shape (segments from) with
                              | Some (One shape) -> Some shape
                              | Some (Each _) | None -> None))
                        payloads )
                | None, Some name ->
                    if of_type name = None then
                      refuse (pointer / "type")
                        "%s is no schema, and none of `types`" name;
                    ("a " ^ name, of_type name)
                | Some _, Some _ | None, None ->
                    refuse pointer
                      "says what it is by one of `from` and `type`, and by no \
                       more";
                    ("it", None)
              in
              Option.iter
                (fun from ->
                  term pointer payloads ~adds:false
                    {
                      reads = Payload;
                      member = Some from;
                      its = None;
                      value = None;
                      as_ = None;
                    })
                from;
              List.iter
                (fun (m : T.rule_member) ->
                  has (pointer / m.member) "sets" ~what shape m.member;
                  term (pointer / m.member) payloads ~adds:false m.value)
                with_)
            rule.added;
          if rule.when_ <> None && not adds then
            refuse (pointer / "when") "is of a thing added, and nothing is";
          if rule.when_ = None <> (rule.otherwise = None) then
            refuse pointer "says `when` or `otherwise` without the other";
          steps (pointer / "steps") keys payloads ~adds ~what state rule.steps;
          Option.iter
            (steps (pointer / "otherwise") keys payloads ~adds ~what state)
            rule.otherwise)
        f.rules)
    rules.functions;
  let of_a_rule =
    List.concat_map
      (fun (f : T.functions_item) ->
        List.concat_map (fun (r : T.rules_item) -> r.events) f.rules)
      rules.functions
  in
  List.iter
    (fun (event, _, _) ->
      match List.length (List.filter (( = ) event) of_a_rule) with
      | 1 -> ()
      | 0 -> refuse "/functions" "%s is recorded, and has no rule" event
      | n -> refuse "/functions" "%s has %d rules" event n)
    stored;
  List.rev !found
