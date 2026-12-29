(* lean_types.exe: the type Lean_types gives a value of each shape, and what it
   writes of it; and what it refuses. That Lean takes what is written, and that
   every event of the cases is of its type, lean/ shows. *)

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

(* The type of a value of [its], called [called], among [others], schemas by their
   names, and what is written of it. *)
let written ?(others = []) ?(called = "Its") its =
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
  let type_ = Lean_types.type_of w ~called its in
  (type_, String.concat "\n" (List.rev w.text))

let is name ?others ?called its type_ lines =
  Alcotest.test_case name `Quick (fun () ->
      Alcotest.(check (pair string string))
        name
        (type_, String.concat "\n" lines)
        (written ?others ?called its))

let refused name ?others ?called its message =
  Alcotest.test_case name `Quick (fun () ->
      Alcotest.check_raises name (Invalid_argument message) (fun () ->
          ignore (written ?others ?called its)))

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
    is "an object with two members that are always lists"
      ~called:"ResourceDescriptor"
      (object_
         [
           ("representations", one_of [ text; list text ]);
           ("entityTypes", list text);
           ("sameAs", list text);
         ])
      "ResourceDescriptor"
      [
        "structure ResourceDescriptor where";
        "  representations : List String";
        "  entityTypes : List String";
        "  sameAs : Option (List String) := none";
        "  deriving DecidableEq, ToJson, FromJson";
      ];
    refused "an object with one that is no list" ~called:"ResourceDescriptor"
      (object_ [ ("entityTypes", text) ])
      "ResourceDescriptorEntityTypes is always a list, and by its schema never \
       one";
  ]

let () = Alcotest.run "lean_types" [ ("shapes", shapes) ]
