(* The vocabulary's commands (ARCHIVIST.md § Vocabulary, profiles and jobs):
   what changes the vocabulary is recorded, what does not is not, and the
   answer says which. What a read of it gives is browse.ml's. *)

open Xynolog_conformance
open Support
open Case

let add_type ?instrument (c : A.client) tag =
  let command = `Assoc [ ("tag", str tag) ] in
  A.ask c "frame:add-entity-type"
    (match instrument with
    | Some instrument -> said_with instrument command
    | None -> command)

let add_schema (c : A.client) schema =
  A.ask c "frame:add-tag-schema" (`Assoc [ ("schema", schema) ])

let entity_type event = Check.at event [ "payload"; "entityType" ]
let schema_of event = Check.at event [ "payload"; "schema" ]
let is_under id event = Check.at (schema_of event) [ "id" ] = str id

(* The events that added the entity type [tag]. *)
let additions w tag =
  List.filter
    (fun e -> of_type "frame:entity-type-added" e && entity_type e = str tag)
    (A.stored w Vocabulary)

(* The schemas recorded under [id], in order. *)
let recorded_under w id =
  List.filter_map
    (fun e ->
      if of_type "frame:tag-schema-added" e && is_under id e then
        Some (schema_of e)
      else None)
    (A.stored w Vocabulary)

let category ?(examples = [ "The sky is blue" ]) name =
  `Assoc
    [
      ("name", str name);
      ("description", str ("What a " ^ name ^ " is"));
      ("examples", strs examples);
    ]

let schema id tags =
  `Assoc
    [
      ("id", str id);
      ("name", str "Toulmin");
      ("description", str "The parts of an argument");
      ("domain", str "general");
      ("tags", `List tags);
    ]

(* The same JSON value, with the members of each object written in the
   opposite order. *)
let rec turned : Yojson.Safe.t -> Yojson.Safe.t = function
  | `Assoc members ->
      `Assoc (List.rev_map (fun (name, value) -> (name, turned value)) members)
  | `List items -> `List (List.map turned items)
  | other -> other

let type_there (w : A.t) =
  let curator = A.person w "curator" and other = A.person w "other" in
  Check.equal "the answer for a new type" (changed true)
    (add_type curator "Repeated");
  Check.equal "the answer for it again" (changed false)
    (add_type curator "Repeated");
  Check.equal "the answer for it from another, who says what they used"
    (changed false)
    (add_type other "Repeated" ~instrument:(made_with "A pencil"));
  let seeded =
    List.hd (Protocol.tables ()).archivist_default_entity_types.entity_types
  in
  Check.equal "the answer for a type the knowledge base began with"
    (changed false) (add_type curator seeded);
  Check.equal "the answer for the type in another case" (changed true)
    (add_type curator "repeated");
  List.iter
    (fun tag ->
      Check.equal
        ("the events that added " ^ tag)
        (`Int 1)
        (`Int (List.length (additions w tag))))
    [ "Repeated"; seeded; "repeated" ];
  (* The facts are published in the order of the events, so one for a repeat
     would have come before the last type's. *)
  let is tag e = entity_type e = str tag in
  ignore
    (A.fact curator "frame:entity-type-added" ~matches:(is "repeated")
      : Yojson.Safe.t);
  Check.equal "the facts of the repeated type"
    (`List (additions w "Repeated"))
    (`List
       (List.filter (is "Repeated")
          (A.facts ~type_:"frame:entity-type-added" curator)))

let schema_there (w : A.t) =
  let curator = A.person w "curator" in
  let id = "repeated" in
  let first = schema id [ category "claim"; category "warrant" ] in
  let one_example_more =
    schema id
      [
        category "claim" ~examples:[ "The sky is blue"; "Grass is green" ];
        category "warrant";
      ]
  in
  let other_order = schema id [ category "warrant"; category "claim" ] in
  List.iter
    (fun (what, schema, whether) ->
      Check.equal ("the answer for " ^ what) (changed whether)
        (add_schema curator schema))
    [
      ("a new schema", first, true);
      ("it again", first, false);
      ("it with its members in another order", turned first, false);
      ("one that differs in an example", one_example_more, true);
      ("that one again", one_example_more, false);
      ("one whose categories are in another order", other_order, true);
      ("the first, which another has replaced", first, true);
    ];
  let changes = `List [ first; one_example_more; other_order; first ] in
  Check.equal "the schemas recorded" changes (`List (recorded_under w id));
  (* As with a type: the last fact is of a schema sent after every repeat. *)
  ignore (add_schema curator (schema "after" []) : Yojson.Safe.t);
  ignore
    (A.fact curator "frame:tag-schema-added" ~matches:(is_under "after")
      : Yojson.Safe.t);
  Check.equal "the schemas published" changes
    (`List
       (List.map schema_of
          (List.filter (is_under id)
             (A.facts ~type_:"frame:tag-schema-added" curator))));
  Check.equal "the schema answered" (`List [ first ])
    (`List
       (List.filter
          (fun s -> Check.at s [ "id" ] = str id)
          (Check.list
             (A.ask curator "browse:tag-schemas-requested" (`Assoc []))
             [ "tagSchemas" ])))

let at_once (w : A.t) =
  let one = A.person w "one" and other = A.person w "other" in
  let both what add =
    let first, second =
      Eio.Fiber.pair (fun () -> add one) (fun () -> add other)
    in
    Check.equal
      ("the two answers for " ^ what)
      (`List [ changed false; changed true ])
      (`List (sorted [ first; second ]))
  in
  (* Several times, since two may still miss each other. *)
  List.iter
    (fun n ->
      let name = Printf.sprintf "At once %d" n in
      both ("the type " ^ name) (fun c -> add_type c name);
      Check.equal
        ("the events that added " ^ name)
        (`Int 1)
        (`Int (List.length (additions w name)));
      let schema = schema name [ category "claim" ] in
      both ("the schema " ^ name) (fun c -> add_schema c schema);
      Check.equal
        ("the schemas recorded under " ^ name)
        (`List [ schema ])
        (`List (recorded_under w name)))
    [ 1; 2; 3; 4; 5 ]

let tests implementations =
  with_archivist implementations "the vocabulary's commands"
    [
      case
        "records an entity type once, and answers that a repeat changed \
         nothing, whoever sends it and whatever they used"
        type_there;
      case
        "records a tag schema when it differs from the one with its id, and \
         answers whether it did"
        schema_there;
      case
        "records once what two send at once, and answers one of them that it \
         changed nothing"
        at_once;
    ]
