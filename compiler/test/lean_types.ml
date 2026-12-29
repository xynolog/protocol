(* lean_types.exe: the type Lean_types gives a value of each shape, and what it
   writes of it; what it refuses; and what a state's type takes from the rules'
   lists and from what the state begins with. That Lean takes what is written,
   and that every event of the cases is of its type, lean/ shows. *)

module T = Tables.Archivist_event_rules

let layer = Schema.empty
let schema l = Schema.Schema l

let of_type ?minimum type_ =
  schema { layer with type_ = Some [ type_ ]; minimum }

let text = of_type String

let enum words =
  schema
    {
      layer with
      type_ = Some [ String ];
      enum = Some (List.map (fun word -> Schema.String_literal word) words);
    }

let list each = schema { layer with type_ = Some [ Array ]; items = Some each }
let one_of ways = schema { layer with one_of = Some ways }

let object_ ?(required = []) properties =
  schema
    {
      layer with
      type_ = Some [ Object ];
      properties = Some properties;
      required = Some required;
    }

let each_member each =
  schema
    { layer with type_ = Some [ Object ]; additional_properties = Some each }

let ref_ name =
  schema
    {
      layer with
      ref_ =
        Some { target = Decode.base ^ name ^ ".json"; file = "x"; pointer = "" };
    }

(* The type of a value of [its], called Its, among [others], schemas by their
   names, and what is written of it. *)
let written ?(others = []) ?lists its =
  let file name = Places.components ^ name ^ ".json" in
  let ids =
    match
      Decode.ids
        (List.map
           (fun (name, _) -> (Decode.base ^ name ^ ".json", file name))
           others)
    with
    | Ok ids -> ids
    | Error _ -> failwith "two schemas have one $id"
  in
  let w =
    Lean_types.writer ~ids ~schema_at:(fun { file = f; _ } ->
        List.find_map
          (fun (name, schema) -> if file name = f then Some schema else None)
          others)
  in
  let type_ = Lean_types.type_of w ?lists ~called:"Its" its in
  (type_, String.concat "\n" (List.rev w.text))

let is name ?others ?lists its type_ lines =
  Alcotest.test_case name `Quick (fun () ->
      Alcotest.(check (pair string string))
        name
        (type_, String.concat "\n" lines)
        (written ?others ?lists its))

let refused name ?others ?lists its message =
  Alcotest.test_case name `Quick (fun () ->
      Alcotest.check_raises name (Invalid_argument message) (fun () ->
          ignore (written ?others ?lists its)))

(* An object of [members], each a Held, is refused where only a's has a list
   of the rules'. *)
let held name members =
  refused name
    ~others:[ ("Held", object_ [ ("texts", list text) ]) ]
    ~lists:
      [
        ( [ "a"; "texts" ],
          { list = "a.texts"; key = None; in_dictionary_order = None } );
      ]
    (object_ (List.map (fun member -> (member, ref_ "Held")) members))
    "Held holds other lists of the rules' in one place than in another"

let thing word = object_ ~required:[ "is" ] [ ("is", enum [ word ]) ]

let shapes =
  [
    is "a string" text "String" [];
    is "a boolean" (of_type Boolean) "Bool" [];
    is "a number" (of_type Number) "JsonNumber" [];
    is "an integer" (of_type Integer) "Int" [];
    is "an integer from 0" (of_type ~minimum:0. Integer) "Nat" [];
    is "an integer from -1" (of_type ~minimum:(-1.) Integer) "Int" [];
    is "a list" (list (list text)) "List (List String)" [];
    is "one or a list" (one_of [ text; list text ]) "OneOrMore String" [];
    is "one or a list of others"
      (one_of [ text; list (of_type Boolean) ])
      "Raw" [];
    is "one of several" (one_of [ text; of_type Boolean ]) "Raw" [];
    is "what is by its members' names"
      (each_member (of_type Boolean))
      "ByKey Bool" [];
    is "an object that states nothing" (of_type Object) "Raw" [];
    is "anything" (Schema.Boolean_schema true) "Raw" [];
    is "a word" (enum [ "a-word" ]) "Just \"a-word\"" [];
    is "words"
      (enum [ "a-word"; "open" ])
      "Its"
      [
        "inductive Its where";
        "  | aWord";
        "  | «open»";
        "  deriving DecidableEq";
        "instance : Words Its := ⟨[";
        "  (\"a-word\", .aWord),";
        "  (\"open\", .«open»)]⟩";
      ];
    is "an object, and what is written within it"
      ~others:[ ("Other", object_ [ ("a", text) ]); ("Named", text) ]
      (object_ ~required:[ "@type"; "other"; "of" ]
         [
           ("@type", enum [ "It" ]);
           ("other", ref_ "Other");
           ("of", object_ [ ("a", ref_ "Named") ]);
           ("more", list (ref_ "Other"));
           ("word", enum [ "b" ]);
         ])
      "Its"
      [
        "structure Other where";
        "  a : Option String := none";
        "  deriving DecidableEq, ToJson, FromJson";
        "structure ItsOf where";
        "  a : Option String := none";
        "  deriving DecidableEq, ToJson, FromJson";
        "structure Its where";
        "  «@type» : Just \"It\" := .just";
        "  other : Other";
        "  of : ItsOf";
        "  more : Option (List Other) := none";
        "  word : Option (Just \"b\") := none";
        "  deriving DecidableEq, ToJson, FromJson";
      ];
    is "an object that something beside its properties is so of"
      (match object_ [ ("a", text) ] with
      | Schema l -> schema { l with one_of = Some [ object_ [ ("b", text) ] ] }
      | other -> other)
      "Raw" [];
    is "one of some objects, by a word each has"
      ~others:[ ("Cat", thing "cat"); ("Dog", thing "dog") ]
      (one_of [ ref_ "Cat"; ref_ "Dog" ])
      "Its"
      [
        "structure Cat where";
        "  is : Just \"cat\" := .just";
        "  deriving DecidableEq, ToJson, FromJson";
        "structure Dog where";
        "  is : Just \"dog\" := .just";
        "  deriving DecidableEq, ToJson, FromJson";
        "inductive Its where";
        "  | cat (a : Cat)";
        "  | dog (a : Dog)";
        "  deriving DecidableEq";
        "instance : ToJson Its := ⟨fun";
        "  | .cat a => toJson a";
        "  | .dog a => toJson a⟩";
        "instance : FromJson Its := ⟨fun j => do";
        "  match ← j.getObjValAs? String \"is\" with";
        "  | \"cat\" => .cat <$> fromJson? j";
        "  | \"dog\" => .dog <$> fromJson? j";
        "  | word => throw s!\"no Its has the is {word}\"⟩";
      ];
    is "one of some objects, of which two have one word"
      ~others:[ ("Cat", thing "cat"); ("Kitten", thing "cat") ]
      (one_of [ ref_ "Cat"; ref_ "Kitten" ])
      "Raw" [];
    refused "two schemas of one name"
      ~others:[ ("ItsOf", object_ [ ("a", text) ]) ]
      (object_ [ ("a", ref_ "ItsOf"); ("of", object_ [ ("b", text) ]) ])
      "ItsOf is what two schemas are called";
    held "a state's list, then the same type outside of one" [ "a"; "b" ];
    held "a type, then the same with a state's list" [ "b"; "a" ];
  ]

(* ── A state ─────────────────────────────────────────────────────────── *)

let spec =
  match Definitions.spec with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let rules = spec.tables.archivist_event_rules

let printed rules =
  String.concat "\n"
    (List.map snd
       (Lean_types.texts ~ids:spec.ids ~schema_at:(Spec.schema_at spec)
          spec.tables.bus_registry rules))

(* The rules, their functions changed by [change], have [now] and not [was] in
   what is printed, where they had [was] and not [now], each of whole lines. *)
let takes name change ~was now =
  Alcotest.test_case name `Quick (fun () ->
      let has rules =
        let text = printed rules in
        let within lines =
          Re.execp (Re.compile (Re.str ("\n" ^ lines ^ "\n"))) text
        in
        (within was, within now)
      in
      Alcotest.(check (pair bool bool)) "as they are" (true, false) (has rules);
      Alcotest.(check (pair bool bool))
        "changed" (false, true)
        (has { rules with functions = List.map change rules.functions }))

let list path change (f : T.functions_item) =
  {
    f with
    lists =
      List.map
        (fun (l : T.lists_item) -> if l.list = path then change l else l)
        f.lists;
  }

let states =
  [
    takes "a list's order"
      (list "tagSchemas" (fun l -> { l with in_dictionary_order = None }))
      ~was:"  tagSchemas : InOrder TagSchema" "  tagSchemas : List TagSchema";
    takes "the key of a list, of a type that has another"
      (list "texts" (fun l -> { l with key = Some "checksum" }))
      ~was:
        "  texts : List (KeyedBy Representation (fun a => a.contentChecksum))"
      "  texts : List Representation";
    takes "a type's own key"
      (list "turns" (fun l -> { l with key = Some "priorTurnId" }))
      ~was:
        "instance : Keyed ConversationTurn String := ⟨fun a => some a.turnId⟩"
      "instance : Keyed ConversationTurn String := ⟨fun a => a.priorTurnId⟩";
    takes "that a member is a list, and always there"
      (fun f ->
        {
          f with
          lists =
            List.filter
              (fun (l : T.lists_item) -> l.list <> "resource.entityTypes")
              f.lists;
        })
      ~was:"  archived : Option Bool := none\n  entityTypes : List String"
      "  archived : Option Bool := none\n\
      \  entityTypes : Option (List String) := none";
    takes "that a state does not begin with a member"
      (fun f ->
        {
          f with
          begins =
            List.filter
              (fun (m : T.rule_member) -> m.member <> "conversationId")
              f.begins;
        })
      ~was:"structure ConversationSoFar where\n  conversationId : String"
      "structure ConversationSoFar where\n\
      \  conversationId : Option String := none";
  ]

let () = Alcotest.run "lean_types" [ ("shapes", shapes); ("states", states) ]
