(* The types of the event rules' functions, printed for Lean (lean/), of the
   schemas and of what archivist/event-rules.json makes of them.

   - [schemas]: each schema that a state, an event or a thing a rule adds
     reaches, under its own name. An object, or an enum, that is written within
     a schema is called by that one's name and its member's.
   - [streams]: an event as it is stored, and for each kind of stream its state,
     what else of `types` the state holds, and what its events carry.

   A type is a value's shape:
   - an object is a structure of its properties, those it does not require
     [Option]s;
   - an object of no properties, whose members are each of one schema, is
     [ByKey] of that one;
   - an enum is its words, and one of a single word is [Just] that word;
   - one thing or a list of them is [OneOrMore] of it;
   - one of some objects, each with a word of its own for one member of them all,
     is an inductive, with a constructor for each;
   - a string, an integer, a number, a boolean and a list are Lean's;
   - any other is [Raw], its JSON.
   What bounds a value is not said (a pattern, a length, a format), but that an
   integer is never less than nothing. Nor is it that an object may have members
   its schema does not state.

   A state differs from its schemas in what the rules say of it:
   - each of `lists` is a list, and always there, whether its schema lets it be
     absent or be one thing. Its type says its order, and what it is of says its
     key;
   - a member that is always there, and that the state does not begin with, is an
     [Option]. *)

module T = Tables.Archivist_event_rules
module R = Tables.Bus_registry

let directory = "specs/lean/Printed/"
let schemas = directory ^ "Schemas.lean"
let streams = directory ^ "EventRules.lean"

type writer = {
  ids : Decode.ids;
  schema_at : Validate.place -> Schema.t option;
  mutable declared : (string * (Schema.t * lists)) list;
      (** Each schema's type, by what it is called. *)
  mutable keys : (string * string) list;
      (** What tells the things of a type apart. *)
  mutable text : string list;  (** Each declaration, the last first. *)
}

(* Those of the rules' lists that a thing holds, each by its path from there. *)
and lists = (string list * T.lists_item) list

let writer ~ids ~schema_at =
  { ids; schema_at; declared = []; keys = []; text = [] }

let bug fmt = Printf.ksprintf invalid_arg fmt
let write w text = w.text <- text :: w.text

let applied f a =
  if String.contains a ' ' then f ^ " (" ^ a ^ ")" else f ^ " " ^ a

(* The lists within the member [name] of what holds [lists]. *)
let within name : lists -> lists =
  List.filter_map (function
    | first :: (_ :: _ as rest), list when first = name -> Some (rest, list)
    | _ -> None)

(* What a type written within the member [name] of [called] is called. *)
let called_within called name =
  called
  ^ String.capitalize_ascii (String.concat "" (String.split_on_char '@' name))

(* A schema, for what it refers to, and what that is called. *)
let rec followed w ~called : Schema.t -> string * Schema.t = function
  | Schema { ref_ = Some reference; _ } -> (
      let file, pointer = Decode.resolve w.ids reference in
      let called =
        if pointer = "" then Places.stem (Filename.basename file) else called
      in
      match w.schema_at { file; pointer } with
      | Some schema -> followed w ~called schema
      | None -> bug "%s#%s, which no schema is at" file pointer)
  | schema -> (called, schema)

let words literals =
  List.fold_right
    (fun (literal : Schema.literal) rest ->
      match (literal, rest) with
      | String_literal word, Some words -> Some (word :: words)
      | _ -> None)
    literals (Some [])

(* The object [schema] is, where nothing beside its properties says what it
   has. *)
let object_of : Schema.t -> _ = function
  | Schema
      {
        type_ = Some [ Object ];
        properties = Some properties;
        required;
        all_of = None;
        any_of = None;
        one_of = None;
        not_ = None;
        _;
      } ->
      Some (properties, Option.value ~default:[] required)
  | _ -> None

(* The member that each of [ways] has a word of its own for, and those words. *)
let tag w ways =
  let single = function
    | Schema.Schema { type_ = Some [ String ]; enum = Some [ word ]; _ } ->
        words [ word ]
    | _ -> None
  in
  let tags way =
    match object_of (snd (followed w ~called:"" way)) with
    | None -> []
    | Some (properties, required) ->
        List.filter_map
          (fun (name, schema) ->
            match single schema with
            | Some [ word ] when List.mem name required -> Some (name, word)
            | _ -> None)
          properties
  in
  match List.map tags ways with
  | first :: rest ->
      List.find_map
        (fun (name, word) ->
          let its = word :: List.filter_map (List.assoc_opt name) rest in
          if
            List.length its = List.length ways
            && List.length (List.sort_uniq compare its) = List.length ways
          then Some (name, its)
          else None)
        first
  | [] -> None

let constructor name = Lean_notation.identifier (String.uncapitalize_ascii name)

(* The type of a value of [schema], which is called [called] where it has no
   name of its own. *)
let rec type_of w ?(lists = []) ~called schema =
  let called, schema = followed w ~called schema in
  let raw = "Raw" in
  match (object_of schema, schema) with
  | Some members, _ ->
      declare w ~called ~lists schema (structure w ~called ~lists members)
  | None, Boolean_schema _ -> raw
  | None, Schema layer -> (
      match layer with
      | { type_ = Some [ String ]; enum = Some literals; _ } -> (
          match words literals with
          | Some [ word ] -> Printf.sprintf "Just %S" word
          | Some words ->
              declare w ~called ~lists schema (fun () -> enum called words)
          | None -> bug "%s, a string, is an enum of what is none" called)
      | { type_ = Some [ String ]; _ } -> "String"
      | { type_ = Some [ Boolean ]; _ } -> "Bool"
      | { type_ = Some [ Number ]; _ } -> "JsonNumber"
      | { type_ = Some [ Integer ]; minimum = Some least; _ } when least >= 0.
        ->
          "Nat"
      | { type_ = Some [ Integer ]; _ } -> "Int"
      | { type_ = Some [ Array ]; items = Some each; _ } ->
          applied "List" (type_of w ~called each)
      | { type_ = Some [ Object ]; additional_properties = Some each; _ }
        when layer.properties = None -> (
          match type_of w ~called each with
          | each when each = raw -> raw
          | each -> applied "ByKey" each)
      | { one_of = Some ways; type_ = None; _ } -> (
          match (ways, tag w ways) with
          | _, Some (member, words) ->
              declare w ~called ~lists schema
                (union w ~called ~member words ways)
          | [ one; Schema { type_ = Some [ Array ]; items = Some each; _ } ], _
            ->
              let one = type_of w ~called one in
              if one <> raw && one = type_of w ~called each then
                applied "OneOrMore" one
              else raw
          | _ -> raw)
      | _ -> raw)

(* Writes what [called] is, once, after each type it is made of. *)
and declare w ~called ~lists schema text =
  (match List.assoc_opt called w.declared with
  | None ->
      w.declared <- (called, (schema, lists)) :: w.declared;
      write w (text ())
  | Some (its, _) when its <> schema ->
      bug "%s is what two schemas are called" called
  | Some (_, its) when lists <> its ->
      bug "%s holds other lists of the rules' in one place than in another"
        called
  | Some _ -> ());
  called

and structure w ~called ~lists (properties, required) () =
  let members =
    List.map
      (fun (name, schema) ->
        member w ~called ~lists ~required:(List.mem name required) name schema)
      properties
  in
  String.concat "\n"
    ((("structure " ^ called ^ " where") :: members)
    @ [ "  deriving DecidableEq, ToJson, FromJson" ])

(* The member [name] of [called]. Where it is one of [lists], a list. *)
and member w ~called ~lists ~required name schema =
  let inner = within name lists and called = called_within called name in
  let is type_ =
    Printf.sprintf "  %s : %s" (Lean_notation.identifier name) type_
  in
  match List.assoc_opt [ name ] lists with
  | Some list ->
      let called, each = each_of w ~called schema in
      let type_ = type_of w ~lists:inner ~called each in
      let key = key_of w each in
      is (listed w ~write:(write w) list ~key type_)
  | None -> (
      match type_of w ~lists:inner ~called schema with
      | type_ when not required -> is (applied "Option" type_) ^ " := none"
      | type_ when String.starts_with ~prefix:"Just " type_ ->
          is type_ ^ " := .just"
      | type_ -> is type_)

(* What each thing is of a list, or of what may be one. *)
and each_of w ~called schema =
  match followed w ~called schema with
  | called, Schema { items = Some each; _ }
  | called, Schema { one_of = Some [ _; Schema { items = Some each; _ } ]; _ }
    ->
      followed w ~called each
  | called, _ -> bug "%s is a list by the rules, and by no schema" called

(* What the member [name] is of a thing of [schema], and whether it is always
   there. *)
and key_of w schema name =
  match object_of schema with
  | Some (properties, required) when List.mem_assoc name properties ->
      ( type_of w ~called:name (List.assoc name properties),
        List.mem name required )
  | _ -> bug "%s is the key of a list, and no member of what it is of" name

(* The type of the list [list], of things that are each a [type_]. A type is
   told apart by the key of the first list that is of it, and is [KeyedBy] the
   key in one that has another. *)
and listed w ~write (list : T.lists_item) ~key type_ =
  let each =
    match list.key with
    | None -> type_
    | Some name -> (
        let its, always = key name in
        let read =
          Printf.sprintf "fun a => %sa.%s"
            (if always then "some " else "")
            (Lean_notation.path name)
        in
        match List.assoc_opt type_ w.keys with
        | None ->
            w.keys <- (type_, name) :: w.keys;
            write
              (Printf.sprintf "instance : Keyed %s %s := ⟨%s⟩" type_ its read);
            type_
        | Some own when own = name -> type_
        | Some _ -> Printf.sprintf "KeyedBy %s (%s)" type_ read)
  in
  applied (if list.in_dictionary_order = None then "List" else "InOrder") each

and enum called words =
  String.concat "\n"
    ([ "inductive " ^ called ^ " where" ]
    @ List.map (fun word -> "  | " ^ Lean_notation.camel word) words
    @ [
        "  deriving DecidableEq";
        Printf.sprintf "instance : Words %s := ⟨[" called;
        String.concat ",\n"
          (List.map
             (fun word ->
               Printf.sprintf "  (%S, .%s)" word (Lean_notation.camel word))
             words)
        ^ "]⟩";
      ])

and union w ~called ~member words ways () =
  let ways = List.map (fun way -> type_of w ~called way) ways in
  let each f = List.map2 f words ways in
  String.concat "\n"
    ([ "inductive " ^ called ^ " where" ]
    @ List.map
        (fun way -> Printf.sprintf "  | %s (a : %s)" (constructor way) way)
        ways
    @ [
        "  deriving DecidableEq";
        Printf.sprintf "instance : ToJson %s := ⟨fun" called;
      ]
    @ [
        String.concat "\n"
          (List.map
             (fun way ->
               Printf.sprintf "  | .%s a => toJson a" (constructor way))
             ways)
        ^ "⟩";
        Printf.sprintf "instance : FromJson %s := ⟨fun j => do" called;
        Printf.sprintf "  match ← j.getObjValAs? String %S with" member;
      ]
    @ each (fun word way ->
        Printf.sprintf "  | %S => .%s <$> fromJson? j" word (constructor way))
    @ [
        Printf.sprintf "  | word => throw s!\"no %s has the %s {word}\"⟩" called
          member;
      ])

(* ── A stream ────────────────────────────────────────────────────────── *)

let component name : Schema.t =
  Schema
    {
      Schema.empty with
      ref_ =
        Some
          {
            Decode.target = Decode.base ^ name ^ ".json";
            file = Event_rules.file;
            pointer = "";
          };
    }

let object_called w name =
  match object_of (snd (followed w ~called:name (component name))) with
  | Some members -> members
  | None -> bug "%s is a state's, and no object" name

(* Writes [type_] of `types`, after each of them it holds, to [write]. Where it
   is a state, it begins with [begun]. *)
let rec named w ~write (rules : T.t) ?begun ~lists (type_ : T.types_item) =
  let holds = Option.value ~default:[] type_.holds in
  let own =
    List.concat_map
      (fun schema ->
        let properties, required = object_called w schema in
        List.filter_map
          (fun (name, its) ->
            if
              List.mem name (Option.value ~default:[] type_.without)
              || List.exists (fun (h : T.holds_item) -> h.member = name) holds
            then None
            else
              let begun = Option.fold ~none:true ~some:(List.mem name) begun in
              Some
                (member w ~called:schema ~lists
                   ~required:(begun && List.mem name required)
                   name its))
          properties)
      type_.is
  in
  let held =
    List.map
      (fun (h : T.holds_item) ->
        let inner = within h.member lists in
        let each, key =
          match
            List.find_opt
              (fun (t : T.types_item) -> t.name = h.list_of)
              rules.types
          with
          | Some t ->
              named w ~write rules ~lists:inner t;
              ( t.name,
                fun name ->
                  List.find_map
                    (fun schema ->
                      if List.mem_assoc name (fst (object_called w schema)) then
                        Some
                          (key_of w
                             (snd
                                (followed w ~called:schema (component schema)))
                             name)
                      else None)
                    t.is
                  |> Option.get )
          | None ->
              let called, schema =
                followed w ~called:h.list_of (component h.list_of)
              in
              (type_of w ~lists:inner ~called schema, key_of w schema)
        in
        Printf.sprintf "  %s : %s"
          (Lean_notation.identifier h.member)
          (match List.assoc_opt [ h.member ] lists with
          | Some list -> listed w ~write list ~key each
          | None -> applied "List" each))
      holds
  in
  write
    (String.concat "\n"
       ((("structure " ^ type_.name ^ " where") :: own)
       @ held
       @ [ "  deriving DecidableEq, ToJson" ]))

(* What an event is but for its `type`, which what it carries says. *)
let stored w =
  let name = "StoredEventResponse" in
  let properties, required = object_called w name in
  let own =
    List.filter
      (fun (member, _) -> member <> "type" && member <> "payload")
      properties
  in
  let each f = List.map (fun (member, _) -> f member) own in
  String.concat "\n"
    ([ "structure Stored (Payload : Type) where" ]
    @ List.map
        (fun (name', schema) ->
          member w ~called:name ~lists:[] ~required:(List.mem name' required)
            name' schema)
        own
    @ [
        "  payload : Payload";
        "instance [Payloads P] : FromJson (Stored P) := ⟨fun j => do return {";
      ]
    @ each (fun member ->
        Printf.sprintf "  %s := ← j.getObjValAs? _ %S"
          (Lean_notation.identifier member)
          member)
    @ [
        "  payload := ← Payloads.read (← j.getObjValAs? _ \"type\") (← \
         j.getObjVal? \"payload\") }⟩";
        "instance [Payloads P] : ToJson (Stored P) := ⟨fun e =>";
        "  let (type, payload) := Payloads.write e.payload";
        "  .mkObj [";
      ]
    @ each (fun member ->
        Printf.sprintf "    (%S, toJson e.%s)," member
          (Lean_notation.identifier member))
    @ [ "    (\"type\", type), (\"payload\", payload)]⟩" ])

(* The namespace of a kind of stream, and what is in it. *)
let stream w (registry : R.t) (rules : T.t) (f : T.functions_item) =
  let text = ref [] in
  let write declared = text := declared :: !text in
  let state =
    List.find (fun (t : T.types_item) -> t.name = f.state) rules.types
  in
  named w ~write rules
    ~begun:
      (List.map
         (fun (m : T.rule_member) ->
           List.hd (String.split_on_char '.' m.member))
         f.begins)
    ~lists:
      (List.map
         (fun (l : T.lists_item) -> (String.split_on_char '.' l.list, l))
         f.lists)
    state;
  let kind = T.bus_registry_kind_value f.stream in
  let events =
    List.filter_map
      (function
        | R.Stored_event { event; payload; stream; _ }
          when R.kind_value stream.kind = kind ->
            Some
              ( event,
                Lean_notation.camel event,
                type_of w ~called:payload (component payload) )
        | _ -> None)
      registry.channels
  in
  let each f = List.map f events in
  write
    (String.concat "\n"
       ([ "inductive Payload where" ]
       @ each (fun (_, constructor, type_) ->
           Printf.sprintf "  | %s (p : %s)" constructor type_)
       @ [ "instance : Payloads Payload where"; "  read" ]
       @ each (fun (event, constructor, _) ->
           Printf.sprintf "    | %S, j => .%s <$> fromJson? j" event constructor)
       @ [
           Printf.sprintf
             "    | type, _ => throw s!\"no event of a %s's stream is {type}\""
             kind;
           "  write";
         ]
       @ each (fun (event, constructor, _) ->
           Printf.sprintf "    | .%s p => (%S, toJson p)" constructor event)));
  write "abbrev Event := Stored Payload";
  let name = String.capitalize_ascii kind in
  Printf.sprintf "namespace %s\n\n%s\n\nend %s" name
    (String.concat "\n\n" (List.rev !text))
    name

(* ── The files ───────────────────────────────────────────────────────── *)

let file ~imports ~says declarations =
  String.concat "\n"
    (List.map (fun name -> "import " ^ name) imports
    @ [ ""; "/-! " ^ says ^ " -/"; ""; "namespace Xynolog" ])
  ^ "\nopen Lean (Json JsonNumber ToJson FromJson toJson fromJson?)\n\n"
  ^ String.concat "\n\n" declarations
  ^ "\n\nend Xynolog\n"

(* Each file, as a path from the repository's root, and its text. *)
let texts ~ids ~schema_at (registry : R.t) (rules : T.t) =
  let w = writer ~ids ~schema_at in
  let streams_ = List.map (stream w registry rules) rules.functions in
  let stored = stored w in
  [
    ( schemas,
      file
        ~imports:[ "Xynolog.Json"; "Xynolog.Lists" ]
        ~says:
          "Protocol's schemas, of those the event rules reach, as `make \
           generate` prints them. In what a state holds, each of the rules' \
           lists is a list, and always there."
        (List.rev w.text) );
    ( streams,
      file ~imports:[ "Printed.Schemas" ]
        ~says:
          "Each kind of stream's state and events, as `make generate` prints \
           them."
        (stored :: streams_) );
  ]
