(* derived.exe SPECS: Model derives from table schemas given as values what it
   derives from their files. Given every JSON Schema the reader read of SPECS,
   and its tables, it derives the models it derives from SPECS, and Tables_ml
   writes the same tables.ml of each. *)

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
  if from_values <> from_files then (
    let lines = String.split_on_char '\n' in
    let rec first n = function
      | a :: rest, b :: rest' when a = b -> first (n + 1) (rest, rest')
      | a, b ->
          let line = function [] -> "(the end)" | l :: _ -> l in
          Printf.eprintf
            "tables.ml from the schemas as values differs at line %d:\n\
            \  from the files:  %s\n\
            \  from the values: %s\n"
            n (line a) (line b)
    in
    first 1 (lines from_files, lines from_values);
    exit 1)
