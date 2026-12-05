(* derive.exe SPECS: every table's model (Model), and the conformance
   harness's (Places.harness_models), as OCaml source on standard output
   (Tables_ml). SPECS is specs/src. Every refusal is printed, and any stops
   the build. *)

open Xynolog_protocol_model

let root =
  match Sys.argv with
  | [| _; root |] -> root
  | _ ->
      prerr_endline "usage: derive.exe SPECS";
      exit 2

let () =
  match Model.derive root with
  | Ok model -> print_string (Tables_ml.write model)
  | Error refusals ->
      List.iter prerr_endline refusals;
      Printf.eprintf "%d refusals\n" (List.length refusals);
      exit 1
