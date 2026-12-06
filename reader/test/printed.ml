(* printed.exe ROOT: the model prints Protocol whole. Each JSON file of ROOT's
   specs/src, and each case of its conformance corpus, is printed from what
   the reader read of it:
   - the printed value is the file's: arrays in order, an object's members
     by name, and a number by its value however it is spelled;
   - the model prints each JSON file of specs/src once, and nothing else;
   - specs/src printed, and read again, is the model it was printed from, so
     what the model keeps in order (an object's properties and $defs, a
     table's maps) is printed in that order;
   - a corpus case printed, and read again, is the case it was printed
     from. *)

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
      prerr_endline "usage: printed.exe ROOT";
      exit 2

let specs = Filename.concat root Repository.specs

(* Where [printed] and [written] are not the same JSON value, each as a
   pointer and what differs there. *)
let rec differences pointer (printed : Yojson.Safe.t) (written : Yojson.Safe.t)
    =
  let at token = pointer ^ "/" ^ Decode.escape token in
  match (printed, written) with
  | `Int a, `Int b when a = b -> []
  | `Float a, `Float b when a = b -> []
  | (`Int a, `Float b | `Float b, `Int a) when Float.of_int a = b -> []
  | `Intlit a, `Intlit b when a = b -> []
  | `List a, `List b when List.length a = List.length b ->
      List.concat
        (List.mapi
           (fun i (a, b) -> differences (at (string_of_int i)) a b)
           (List.combine a b))
  | `Assoc a, `Assoc b ->
      let names members = List.sort_uniq compare (List.map fst members) in
      List.concat_map
        (fun name ->
          match (List.assoc_opt name a, List.assoc_opt name b) with
          | Some a, Some b -> differences (at name) a b
          | Some _, None -> [ (at name, "printed, and the file has none") ]
          | None, Some _ -> [ (at name, "in the file, and not printed") ]
          | None, None -> [])
        (List.sort_uniq compare (names a @ names b))
  | printed, written when printed = written -> []
  | printed, written ->
      [
        ( pointer,
          Printf.sprintf "printed %s, and the file has %s"
            (Yojson.Safe.to_string printed)
            (Yojson.Safe.to_string written) );
      ]

let held_to_file ~path file printed =
  match
    differences "" printed (Yojson.Safe.from_file (Filename.concat path file))
  with
  | [] -> ()
  | found ->
      List.iter
        (fun (pointer, what) ->
          fail "%s: %s: %s" file (if pointer = "" then "/" else pointer) what)
        found

let rec copy_tree source target =
  if Sys.is_directory source then (
    Sys.mkdir target 0o755;
    Array.iter
      (fun name ->
        copy_tree (Filename.concat source name) (Filename.concat target name))
      (Sys.readdir source))
  else if not (Filename.check_suffix source ".json") then
    Out_channel.with_open_bin target (fun out ->
        Out_channel.output_string out
          (In_channel.with_open_bin source In_channel.input_all))

let () =
  match Spec.load specs with
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      fail "the reader refuses %s" specs
  | Ok spec -> (
      let printed = Spec.files spec in
      let written = Places.json_files specs "" in
      let named = List.map fst printed in
      List.iter
        (fun file ->
          if not (List.mem file named) then
            fail "%s: a JSON file of specs/src the model does not print" file)
        written;
      List.iter
        (fun file ->
          match List.filter (( = ) file) named with
          | [ _ ] when List.mem file written -> ()
          | [ _ ] -> fail "%s: printed, and specs/src has no such file" file
          | _ -> fail "%s: printed more than once" file)
        (List.sort_uniq compare named);
      List.iter (fun (file, json) -> held_to_file ~path:specs file json) printed;
      (* specs/src as printed: its JSON files the model's, its other files
         as they are. *)
      let reprinted = Filename.concat (Filename.temp_dir "printed" "") "src" in
      copy_tree specs reprinted;
      List.iter
        (fun (file, json) ->
          match Repository.canonical json with
          | Error what -> fail "%s: cannot be spelled: %s" file what
          | Ok text ->
              Out_channel.with_open_bin (Filename.concat reprinted file)
                (fun out -> Out_channel.output_string out text))
        printed;
      match Spec.load reprinted with
      | Error errors ->
          List.iter
            (fun e -> prerr_endline (Decode.error_to_string e))
            (List.filteri (fun i _ -> i < 20) errors);
          fail "the reader refuses specs/src as printed: %d refusals"
            (List.length errors)
      | Ok again ->
          let same what a b =
            if a <> b then
              fail "%s: read again, it is not what was printed" what
          in
          same "openapi.json" again.gateway spec.gateway;
          same "archivist/openapi.json" again.archivist spec.archivist;
          same "the path items" again.path_items spec.path_items;
          same "the parameters" again.parameters spec.parameters;
          same "the responses" again.responses spec.responses;
          same "the JSON Schemas" again.schemas spec.schemas;
          same "the services' schemas" again.services spec.services;
          same "the tables" again.tables spec.tables;
          same "the table files" again.table_files spec.table_files)

(* Each corpus case, printed from its model. *)
let () =
  List.iter
    (fun layer ->
      let directory = Places.layer_directory layer in
      match Corpus.load ~root layer with
      | Error errors ->
          List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
          fail "%s: the reader refuses it" directory
      | Ok [] -> fail "%s: holds no case" directory
      | Ok cases ->
          List.iter
            (fun (case : Corpus.case) ->
              let printed = Corpus.encode case in
              let file = Corpus.file case in
              held_to_file ~path:root file printed;
              match Decode.run ~file printed Corpus.Case.decode with
              | Ok again when again = case.case -> ()
              | Ok _ -> fail "%s: read again, it is not what was printed" file
              | Error e ->
                  fail "%s: printed, it is refused: %s" file
                    (Decode.error_to_string e))
            cases)
    Places.corpus

let () =
  if !failures > 0 then (
    Printf.eprintf "%d failures\n" !failures;
    exit 1)
