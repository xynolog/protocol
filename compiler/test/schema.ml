(* The one recursion over a schema: [children] names every schema a layer
   holds, [map] rewrites exactly those in that order, and [cata] and [para]
   fold over them. Checked over schemas drawn from a seeded generator.

   And what Protocol refuses of a schema that its type admits, each refusal
   naming x.json and the JSON Pointer of the keyword refused. *)

let case name test = Alcotest.test_case name `Quick test

(* A schema of at most [depth] levels, each keyword that holds schemas
   stated or not at random. *)
let rec draw state depth : Schema.t =
  let chance () = Random.State.int state 3 = 0 in
  if depth = 0 || Random.State.int state 5 = 0 then
    if chance () then Boolean_schema (Random.State.bool state)
    else
      Schema
        {
          Schema.empty with
          title = Some (string_of_int (Random.State.bits state));
        }
  else
    let child () = draw state (depth - 1) in
    let some f = if chance () then Some (f ()) else None in
    let several () =
      List.init (1 + Random.State.int state 3) (fun _ -> child ())
    in
    Schema
      {
        Schema.empty with
        ref_ =
          some (fun () ->
              { Decode.target = "a.json"; file = "b.json"; pointer = "/$ref" });
        title = some (fun () -> string_of_int (Random.State.bits state));
        properties =
          some (fun () ->
              List.mapi (fun i s -> (Printf.sprintf "p%d" i, s)) (several ()));
        additional_properties = some child;
        unevaluated_properties = some child;
        property_names = some child;
        items = some child;
        all_of = some several;
        any_of = some several;
        one_of = some several;
        not_ = some child;
        defs =
          some (fun () ->
              List.mapi (fun i s -> (Printf.sprintf "D%d" i, s)) (several ()));
      }

let drawn =
  let state = Random.State.make [| 20261117 |] in
  List.init 500 (fun _ -> draw state 5)

let identity schema =
  Schema.cata
    ~boolean:(fun b -> Schema.Boolean_schema b)
    ~schema:(fun l -> Schema.Schema l)
    schema

let layers =
  List.filter_map
    (function Schema.Schema l -> Some l | Boolean_schema _ -> None)
    drawn

let size =
  Schema.cata
    ~boolean:(fun _ -> 1)
    ~schema:(fun l -> List.fold_left ( + ) 1 (Schema.children l))

let rec counted = function
  | Schema.Boolean_schema _ -> 1
  | Schema l -> List.fold_left (fun n c -> n + counted c) 1 (Schema.children l)

(* What Protocol refuses of [schema], at x.json's root. *)
let refused schema =
  let found = ref [] in
  ignore
    (Author.stamp_schema
       (Author.checking (fun error -> found := error :: !found))
       "x.json" "" schema
      : Schema.t);
  List.rev_map Decode.error_to_string !found

let refuses schema expected () =
  Alcotest.(check (list string)) "refused" expected (refused schema)

let schema = Author.schema

let () =
  Alcotest.run "schema"
    [
      ( "fold",
        [
          case "cata with the identity algebra rebuilds the schema" (fun () ->
              List.iter
                (fun s -> Alcotest.(check bool) "rebuilt" true (identity s = s))
                drawn);
          case "para with the identity algebra rebuilds the schema" (fun () ->
              List.iter
                (fun s ->
                  let rebuilt =
                    Schema.para
                      ~boolean:(fun b -> Schema.Boolean_schema b)
                      ~schema:(fun l -> Schema.Schema (Schema.map fst l))
                      s
                  in
                  Alcotest.(check bool) "rebuilt" true (rebuilt = s))
                drawn);
          case "para's results are cata's" (fun () ->
              List.iter
                (fun s ->
                  let folded =
                    Schema.para
                      ~boolean:(fun _ -> 1)
                      ~schema:(fun l ->
                        List.fold_left ( + ) 1
                          (Schema.children (Schema.map snd l)))
                      s
                  in
                  Alcotest.(check int) "size" (size s) folded)
                drawn);
          case "cata visits every schema once" (fun () ->
              List.iter
                (fun s -> Alcotest.(check int) "size" (counted s) (size s))
                drawn);
        ] );
      ( "children",
        [
          case "map rewrites exactly the children, in their order" (fun () ->
              List.iter
                (fun l ->
                  let seen = ref [] in
                  let mapped =
                    Schema.map
                      (fun c ->
                        seen := c :: !seen;
                        Some c)
                      l
                  in
                  Alcotest.(check bool)
                    "children of map" true
                    (Schema.children mapped
                    = List.map Option.some (Schema.children l));
                  Alcotest.(check bool)
                    "visited in order" true
                    (List.rev !seen = Schema.children l))
                layers);
          case "every keyword that holds schemas is a child" (fun () ->
              let leaf n : Schema.t =
                Schema { Schema.empty with title = Some (string_of_int n) }
              in
              let every =
                {
                  Schema.empty with
                  properties = Some [ ("a", leaf 0); ("b", leaf 1) ];
                  additional_properties = Some (leaf 2);
                  unevaluated_properties = Some (leaf 3);
                  property_names = Some (leaf 4);
                  items = Some (leaf 5);
                  all_of = Some [ leaf 6 ];
                  any_of = Some [ leaf 7 ];
                  one_of = Some [ leaf 8 ];
                  not_ = Some (leaf 9);
                  defs = Some [ ("A", leaf 10) ];
                }
              in
              Alcotest.(check bool)
                "children" true
                (Schema.children every = List.init 11 leaf));
        ] );
      ( "runtime",
        [
          case "a validator reads each keyword that holds a value" (fun () ->
              let stated : Schema.t =
                Schema { Schema.empty with type_ = Some [ String ] }
              in
              let every : Schema.t =
                Schema
                  {
                    Schema.empty with
                    const = Some (Bool_literal true);
                    property_names = Some stated;
                    min_properties = Some 1;
                    not_ = Some stated;
                  }
              in
              Alcotest.(check string)
                "runtime"
                {|{"const":true,"propertyNames":{"type":"string"},"minProperties":1,"not":{"type":"string"}}|}
                (Yojson.Safe.to_string (Schema.runtime every)));
        ] );
      ( "refusals",
        [
          case "an enum value of another type"
            (refuses
               (schema ~type_:[ String ]
                  ~enum:[ String_literal "a"; Int_literal 7 ]
                  ())
               [ "x.json: /enum: holds 7, which is none of string" ]);
          case "a const of none of its types"
            (refuses
               (schema ~type_:[ String; Null ] ~const:(Bool_literal true) ())
               [ "x.json: /const: holds true, which is none of string, null" ]);
          case "an integer enum value of a number"
            (refuses (schema ~type_:[ Number ] ~enum:[ Int_literal 1 ] ()) []);
          case "items under another type"
            (refuses
               (schema ~type_:[ Object ] ~items:(schema ()) ())
               [
                 "x.json: /items: items under type object: only array has items";
               ]);
          case "properties under another type"
            (refuses
               (schema ~type_:[ String ] ~properties:[] ())
               [
                 "x.json: /properties: properties under type string: only \
                  object has properties";
               ]);
          case "a stream of bytes"
            (refuses (schema ~type_:[ String ] ~format:Binary ~stream:() ()) []);
          case "a stream under another type"
            (refuses
               (schema ~type_:[ Object ] ~format:Binary ~stream:() ())
               [
                 "x.json: /x-xynolog-stream: x-xynolog-stream under type \
                  object: only string has x-xynolog-stream";
               ]);
          case "a stream of no bytes"
            (refuses
               (schema ~type_:[ String ] ~stream:() ())
               [
                 "x.json: /x-xynolog-stream: x-xynolog-stream without format \
                  binary: only bytes are a stream";
               ]);
          case "codes of no vocabulary"
            (refuses
               (schema ~type_:[ String ] ~codes:[] ())
               [ "x.json: /x-xynolog-codes: expected a non-empty array" ]);
          case "a source of bytes"
            (refuses (schema ~type_:[ String ] ~format:Binary ~source:() ()) []);
          case "a source of no bytes"
            (refuses
               (schema ~type_:[ String ] ~source:() ())
               [
                 "x.json: /x-xynolog-source: x-xynolog-source without format \
                  binary: only bytes are a source";
               ]);
          case "a source that is a stream"
            (refuses
               (schema ~type_:[ String ] ~format:Binary ~stream:() ~source:() ())
               [
                 "x.json: /x-xynolog-source: x-xynolog-source beside \
                  x-xynolog-stream: bytes opened afresh are not bytes read \
                  once";
               ]);
          case "a source its host may hold"
            (refuses
               (schema ~type_:[ String ] ~format:Binary ~source:() ~held:() ())
               []);
          case "bytes held that are no source"
            (refuses
               (schema ~type_:[ String ] ~format:Binary ~held:() ())
               [
                 "x.json: /x-xynolog-held: x-xynolog-held without \
                  x-xynolog-source: only a source of bytes is held by its host";
               ]);
          case "a nested place, escaped"
            (refuses
               (schema
                  ~properties:
                    [
                      ( "a/b~c",
                        schema ~type_:[ String ] ~enum:[ Int_literal 7 ] () );
                    ]
                  ())
               [
                 "x.json: /properties/a~1b~0c/enum: holds 7, which is none of \
                  string";
               ]);
        ] );
    ]
