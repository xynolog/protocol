(* Protocol's schemas and its recorded events, printed as types for Lean
   (lean/), which says what each event changes.

   - [schemas]: each schema that an event, or what a stream adds up to, reaches,
     under its own name. An object, or an enum, that is written within a schema
     is called by that one's name and its member's.
   - [events]: an event as it is stored, and for each kind of stream what its
     events carry.
   - [steward]: what the Steward's rules and the cases of them are made of.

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
   its schema does not state. *)

module R = Tables.Bus_registry

let directory = "specs/lean/Printed/"
let schemas = directory ^ "Schemas.lean"
let events = directory ^ "Events.lean"
let steward = directory ^ "Steward.lean"

(* The members that are lists, and always there, though their schema lets each
   be absent, or be one thing: a resource's state begins with them as lists. *)
let always_lists =
  [ ("ResourceDescriptor", [ "representations"; "entityTypes" ]) ]

(* What the stream of each kind adds up to, as Protocol's schemas have it. *)
let adds_up_to : R.kind -> string list = function
  | Resource -> [ "ResourceView" ]
  | Vocabulary -> [ "EntityTypesProjection"; "TagSchemasProjection" ]
  | Principal -> [ "ProfilesProjection" ]
  | Conversation -> [ "Conversation"; "ConversationRunDetail" ]

(* Each kind of stream that an event is recorded in. *)
let kinds (registry : R.t) =
  List.sort_uniq compare
    (List.filter_map
       (function R.Stored_event { stream; _ } -> Some stream.kind | _ -> None)
       registry.channels)

let namespace kind = String.capitalize_ascii (R.kind_value kind)

type writer = {
  ids : Decode.ids;
  schema_at : Validate.place -> Schema.t option;
  mutable named : (string * Schema.t) list;
      (** What a schema is called wherever it is written, though it is no file
          of its own. *)
  mutable declared : (string * Schema.t) list;
      (** Each schema's type, by what it is called. *)
  mutable text : string list;  (** Each declaration, the last first. *)
}

let writer ~ids ~schema_at =
  { ids; schema_at; named = []; declared = []; text = [] }

let bug fmt = Printf.ksprintf invalid_arg fmt
let write w text = w.text <- text :: w.text

let applied f a =
  if String.contains a ' ' then f ^ " (" ^ a ^ ")" else f ^ " " ^ a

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
let rec type_of w ~called schema =
  let called, schema = followed w ~called schema in
  let called =
    match List.find_opt (fun (_, its) -> its = schema) w.named with
    | Some (name, _) -> name
    | None -> called
  in
  let raw = "Raw" in
  match (object_of schema, schema) with
  | Some members, _ -> declare w ~called schema (structure w ~called members)
  | None, Boolean_schema _ -> raw
  | None, Schema layer -> (
      match layer with
      | { type_ = Some [ String ]; enum = Some literals; _ } -> (
          match words literals with
          | Some [ word ] -> Printf.sprintf "Just %S" word
          | Some words -> declare w ~called schema (fun () -> enum called words)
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
              declare w ~called schema (union w ~called ~member words ways)
          | [ one; Schema { type_ = Some [ Array ]; items = Some each; _ } ], _
            ->
              let one = type_of w ~called one in
              if one <> raw && one = type_of w ~called each then
                applied "OneOrMore" one
              else raw
          | _ -> raw)
      | _ -> raw)

(* Writes what [called] is, once, after each type it is made of. *)
and declare w ~called schema text =
  (match List.assoc_opt called w.declared with
  | None ->
      w.declared <- (called, schema) :: w.declared;
      write w (text ())
  | Some its when its <> schema ->
      bug "%s is what two schemas are called" called
  | Some _ -> ());
  called

and structure w ~called (properties, required) () =
  let members =
    List.map
      (fun (name, schema) ->
        member w ~called ~required:(List.mem name required) name schema)
      properties
  in
  String.concat "\n"
    ((("structure " ^ called ^ " where") :: members)
    @ [ "  deriving DecidableEq, ToJson, FromJson" ])

and member w ~called ~required name schema =
  let always_list =
    List.mem name
      (Option.value ~default:[] (List.assoc_opt called always_lists))
  in
  let called = called_within called name in
  let is type_ =
    Printf.sprintf "  %s : %s" (Lean_notation.identifier name) type_
  in
  if always_list then is (applied "List" (type_of_each w ~called schema))
  else
    match type_of w ~called schema with
    | type_ when not required -> is (applied "Option" type_) ^ " := none"
    | type_ when String.starts_with ~prefix:"Just " type_ ->
        is type_ ^ " := .just"
    | type_ -> is type_

(* The type of each thing of a list, or of what may be one. *)
and type_of_each w ~called schema =
  match followed w ~called schema with
  | called, Schema { items = Some each; _ }
  | called, Schema { one_of = Some [ _; Schema { items = Some each; _ } ]; _ }
    ->
      type_of w ~called each
  | called, _ -> bug "%s is always a list, and by its schema never one" called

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
            file = Registry_rules.file;
            pointer = "";
          };
    }

let object_called w name =
  match object_of (snd (followed w ~called:name (component name))) with
  | Some members -> members
  | None -> bug "%s is no object" name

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
          member w ~called:name ~required:(List.mem name' required) name' schema)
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

(* The namespace of a kind of stream: what its events carry. *)
let stream w (registry : R.t) kind =
  List.iter
    (fun name -> ignore (type_of w ~called:name (component name)))
    (adds_up_to kind);
  let events =
    List.filter_map
      (function
        | R.Stored_event { event; payload; stream; _ } when stream.kind = kind
          ->
            Some
              ( event,
                Lean_notation.camel event,
                type_of w ~called:payload (component payload) )
        | _ -> None)
      registry.channels
  in
  let each f = List.map f events in
  let name = namespace kind in
  String.concat "\n"
    ([ "namespace " ^ name; ""; "inductive Payload where" ]
    @ each (fun (_, constructor, type_) ->
        Printf.sprintf "  | %s (p : %s)" constructor type_)
    @ [ "instance : Payloads Payload where"; "  read" ]
    @ each (fun (event, constructor, _) ->
        Printf.sprintf "    | %S, j => .%s <$> fromJson? j" event constructor)
    @ [
        Printf.sprintf
          "    | type, _ => throw s!\"no event of a %s's stream is {type}\""
          (R.kind_value kind);
        "  write";
      ]
    @ each (fun (event, constructor, _) ->
        Printf.sprintf "    | .%s p => (%S, toJson p)" constructor event)
    @ [ ""; "abbrev Event := Stored Payload"; ""; "end " ^ name ])

(* ── The Steward's rules ─────────────────────────────────────────────── *)

(* What a part of a table of the Steward's is called, and where it is. *)
let steward_parts =
  [
    ( "StewardFact",
      "steward/StewardWords.json",
      "/properties/facts/items/properties/word" );
    ( "StewardPart",
      "steward/StewardRules.json",
      "/properties/rules/items/properties/where/items" );
    ( "StewardDefinition",
      "steward/StewardRules.json",
      "/properties/definitions/items" );
    ("StewardRule", "steward/StewardRules.json", "/properties/rules/items");
    ( "StewardRuleCase",
      "steward/StewardRuleCases.json",
      "/properties/cases/items" );
  ]

let write_steward w =
  let parts =
    List.map
      (fun (name, file, pointer) ->
        match w.schema_at { file; pointer } with
        | Some schema -> (name, schema)
        | None -> bug "%s#%s, which no schema is at" file pointer)
      steward_parts
  in
  w.named <- parts;
  List.iter (fun (name, schema) -> ignore (type_of w ~called:name schema)) parts

(* ── The files ───────────────────────────────────────────────────────── *)

let file ~imports ~says declarations =
  String.concat "\n"
    (List.map (fun name -> "import " ^ name) imports
    @ [ ""; "/-! " ^ says ^ " -/"; ""; "namespace Xynolog" ])
  ^ "\nopen Lean (Json JsonNumber ToJson FromJson toJson fromJson?)\n\n"
  ^ String.concat "\n\n" declarations
  ^ "\n\nend Xynolog\n"

(* Each file, as a path from the repository's root, and its text. *)
let texts ~ids ~schema_at (registry : R.t) =
  let w = writer ~ids ~schema_at in
  let streams = List.map (stream w registry) (kinds registry) in
  let stored = stored w in
  let of_events = w.text in
  w.text <- [];
  write_steward w;
  [
    ( schemas,
      file ~imports:[ "Xynolog.Json" ]
        ~says:
          "Protocol's schemas, of those that an event, or what a stream adds \
           up to, reaches, as `make generate` prints them. What each is, \
           compiler/lib/lean_types.ml says."
        (List.rev of_events) );
    ( events,
      file ~imports:[ "Printed.Schemas" ]
        ~says:
          "The events of each kind of stream, as `make generate` prints them."
        (stored :: streams) );
    ( steward,
      file ~imports:[ "Printed.Schemas" ]
        ~says:
          "What the Steward's rules and the cases of them are made of, as \
           `make generate` prints it."
        (List.rev w.text) );
  ]
