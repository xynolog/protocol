(* defined.exe ROOT: what definitions/ writes of Protocol is what the reader
   reads at ROOT. The printer writes each file of specs/src and each case of
   the corpus from Definitions as ROOT holds it, and Spec, lowered from
   definitions/, is the Spec the reader reads, field by field, as the corpus's
   cases are. *)

let failures = ref 0

let fail fmt =
  Printf.ksprintf
    (fun message ->
      incr failures;
      prerr_endline message)
    fmt

let root =
  match Sys.argv with
  | [| _; root |] -> root
  | _ ->
      prerr_endline "usage: defined.exe ROOT";
      exit 2

let read = function
  | Ok value -> value
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let defined = read Definitions.spec
let spec = read (Spec.load (Filename.concat root Repository.specs))
let cases = read (Corpus.all ~root)

let () =
  List.iter
    (fun e -> fail "%s" (Decode.error_to_string e))
    (Print.unprinted ~root defined Definitions.cases);
  let same what a b =
    if a <> b then fail "%s: defined, it is not what the reader read" what
  in
  same "the gateway's document" defined.gateway spec.gateway;
  same "Archivist's document" defined.archivist spec.archivist;
  same "the path items" defined.path_items spec.path_items;
  same "the parameters" defined.parameters spec.parameters;
  same "the responses" defined.responses spec.responses;
  same "the JSON Schemas" defined.schemas spec.schemas;
  same "the services' schemas" defined.services spec.services;
  same "the tables" defined.tables spec.tables;
  same "the table files" defined.table_files spec.table_files;
  let by_file =
    List.sort (fun (a : Corpus.case) (b : Corpus.case) -> compare a.file b.file)
  in
  same "the corpus" (by_file Definitions.cases) (by_file cases);
  if !failures > 0 then (
    Printf.eprintf "%d failures\n" !failures;
    exit 1)
