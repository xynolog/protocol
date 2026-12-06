(* derived.exe SPECS: Model derives from table schemas given as values what it
   derives from their files. Given every JSON Schema the reader read of SPECS,
   and its tables, it derives the models it derives from SPECS; so it does of
   definitions/' JSON Schemas, placed (Model.of_placed); and Tables_ml writes
   the same tables.ml of each, which defines no name twice where the last
   would hide the first. Placed off an area's top, a table's schema stops it. A schema given as a value is held to
   what its decoder admits and Protocol does not, as one read from its file
   is: a table's schema with a oneOf of no schema is refused. *)

let specs =
  match Sys.argv with
  | [| _; specs |] -> specs
  | _ ->
      prerr_endline "usage: derived.exe SPECS";
      exit 2

let refused refusals what =
  List.iter prerr_endline refusals;
  prerr_endline what;
  exit 1

(* Each name a module of [text], a tables.ml, defines at its top twice, and
   each the file defines twice outside its modules: OCaml lets the last hide
   the first. *)
let defined_twice text =
  let within = ref "" and seen = Hashtbl.create 64 and twice = ref [] in
  let after prefix line =
    if String.starts_with ~prefix line then
      let rest =
        String.sub line (String.length prefix)
          (String.length line - String.length prefix)
      in
      match String.index_opt rest ')' with
      | Some close when String.starts_with ~prefix:"(" rest ->
          Some (String.sub rest 0 (close + 1))
      | _ -> Some (List.hd (String.split_on_char ' ' rest))
    else None
  in
  List.iter
    (fun line ->
      match (after "module " line, line) with
      | Some name, _ ->
          within := name;
          Hashtbl.reset seen
      | None, "end" ->
          within := "";
          Hashtbl.reset seen
      | None, _ -> (
          match
            List.find_map
              (fun prefix -> after prefix line)
              [ "let rec "; "let "; "and " ]
          with
          | Some name when Hashtbl.mem seen name ->
              twice := (!within ^ "." ^ name) :: !twice
          | Some name -> Hashtbl.replace seen name ()
          | None -> ()))
    (String.split_on_char '\n' text);
  List.rev !twice

let () =
  let spec =
    match Spec.load specs with
    | Ok spec -> spec
    | Error errors ->
        refused
          (List.map Decode.error_to_string errors)
          "the reader refuses SPECS"
  in
  let from_files =
    match Model.derive specs with
    | Ok model -> Tables_ml.write model
    | Error refusals -> refused refusals "Model refuses SPECS' files"
  in
  let from_values =
    match
      Model.of_schemas ~tables:spec.table_files ~harness:Places.harness_models
        spec.schemas
    with
    | Ok model -> Tables_ml.write model
    | Error refusals -> refused refusals "Model refuses the schemas as values"
  in
  let from_definitions =
    match
      Model.of_placed ~harness:Places.harness_models
        Definitions_schemas.Index.schemas
    with
    | Ok model -> Tables_ml.write model
    | Error refusals -> refused refusals "Model refuses definitions/' schemas"
  in
  let differs what text =
    if text <> from_files then (
      let lines = String.split_on_char '\n' in
      let rec first n = function
        | a :: rest, b :: rest' when a = b -> first (n + 1) (rest, rest')
        | a, b ->
            let line = function [] -> "(the end)" | l :: _ -> l in
            Printf.eprintf
              "tables.ml from %s differs at line %d:\n\
              \  from the files: %s\n\
              \  from %s: %s\n"
              what n (line a) what (line b)
      in
      first 1 (lines from_files, lines text);
      exit 1)
  in
  differs "the schemas as values" from_values;
  differs "definitions/' schemas" from_definitions;
  (match defined_twice from_files with
  | [] -> ()
  | twice ->
      refused twice
        "tables.ml defines each of these twice, the last hiding the first");
  let file = "retry/RetryCases.json" in
  let expected =
    file ^ ": /properties/rules/items/oneOf: expected a non-empty array"
  in
  let keywords change : Schema.t -> Schema.t = function
    | Schema layer -> Schema (change layer)
    | Boolean_schema _ -> failwith "a boolean schema"
  in
  let rules_one_of_emptied =
    keywords (fun root ->
        {
          root with
          properties =
            Option.map
              (List.map (fun (name, property) ->
                   if name <> "rules" then (name, property)
                   else
                     ( name,
                       keywords
                         (fun rules ->
                           {
                             rules with
                             items =
                               Option.map
                                 (keywords (fun items ->
                                      { items with one_of = Some [] }))
                                 rules.items;
                           })
                         property )))
              root.properties;
        })
  in
  let emptied =
    List.map
      (fun (schema_file, schema) ->
        if schema_file = file then (schema_file, rules_one_of_emptied schema)
        else (schema_file, schema))
      spec.schemas
  in
  match
    Model.of_schemas ~tables:spec.table_files ~harness:Places.harness_models
      emptied
  with
  | Error refusals when List.mem expected refusals -> ()
  | Error refusals ->
      refused refusals
        ("Model refuses a table's schema with a oneOf of no schema, but not \
          with:\n\
         \  " ^ expected)
  | Ok _ ->
      refused []
        ("Model derives a table's schema with a oneOf of no schema, which it \
          refuses with:\n\
         \  " ^ expected)

(* A table's schema placed off an area's top places its table where no table
   may be (Places.area_and_stem): derive.exe, and so the build, stops at it. *)
let () =
  let expected =
    "media-types/nested/extra-cases.json is not <area>/<stem>.json, where a \
     table is"
  in
  match
    Model.of_placed ~harness:[]
      [
        Author.table_schema "media-types/nested" "extra-cases"
          (Author.schema ());
      ]
  with
  | exception Invalid_argument message when message = expected -> ()
  | exception Invalid_argument message ->
      refused [ message ]
        ("Model stops at a table's schema off an area's top, but not with:\n  "
       ^ expected)
  | _ ->
      refused []
        ("Model derives a table's schema off an area's top, at which it stops \
          with:\n\
         \  " ^ expected)
