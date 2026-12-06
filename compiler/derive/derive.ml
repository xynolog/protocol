(* derive.exe: every table's model (Model), and the conformance harness's
   (Places.harness_models), derived from definitions/' JSON Schemas as values
   (Definitions_schemas.Index), as OCaml source on standard output
   (Tables_ml). Every refusal is printed, and any stops the build. *)

open Xynolog_protocol_model

let () =
  match
    Model.of_placed ~harness:Places.harness_models
      Definitions_schemas.Index.schemas
  with
  | Ok model -> print_string (Tables_ml.write model)
  | Error refusals ->
      List.iter prerr_endline refusals;
      Printf.eprintf "%d refusals\n" (List.length refusals);
      exit 1
