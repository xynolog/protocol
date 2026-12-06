(* derived.exe: Model derives the tables from definitions/' JSON Schemas,
   placed (Model.of_placed), and Tables_ml writes of them a tables.ml that
   defines no name twice where the last would hide the first. A table's
   schema with a oneOf of no schema is refused, and one placed off an area's
   top stops it. *)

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
    match Definitions.spec with
    | Ok spec -> spec
    | Error errors ->
        refused
          (List.map Decode.error_to_string errors)
          "definitions/ is refused"
  in
  (match
     Model.of_placed ~harness:Places.harness_models
       Definitions_schemas.Index.schemas
   with
  | Error refusals -> refused refusals "Model refuses definitions/' schemas"
  | Ok model -> (
      match defined_twice (Tables_ml.write model) with
      | [] -> ()
      | twice ->
          refused twice
            "tables.ml defines each of these twice, the last hiding the first"));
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
