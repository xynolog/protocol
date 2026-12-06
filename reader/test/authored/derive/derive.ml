(* The fixtures' derive.exe: the models of the fixtures' table schemas, as
   Tables_ml writes them, derived from the schemas as values. *)

open Authored_schemas

let schemas =
  [
    Case_table.v;
    Principals.Principals_kind_cases.v;
    Gateway.Gateway_media_token.v;
  ]

let tables =
  List.filter_map
    (fun schema ->
      match Author.place schema with
      | Places.Table_schema (area, stem) ->
          Some (Places.file (Table (area, stem)))
      | _ -> None)
    schemas

let () =
  match
    Model.of_schemas ~tables ~harness:[] (List.map Author.lower schemas)
  with
  | Ok model -> print_string (Tables_ml.write model)
  | Error refusals ->
      List.iter prerr_endline refusals;
      exit 1
