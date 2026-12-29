(* Each OpenAPI document of [spec] as one file (Bundle), as a path from the
   repository's root and its value, bundled of each JSON file of specs/src as
   the printer writes it. *)
let bundles (spec : Spec.t) =
  Result.bind (Spec.printed spec) (fun files ->
      Spec.all
        (List.map
           (fun (source, bundled) ->
             Result.map_error
               (fun error -> [ error ])
               (Result.map
                  (fun json -> (bundled, json))
                  (Bundle.document ~ids:spec.ids ~files source)))
           Bundle.documents))

(* [texts], when they are each file [modules] names and no other: or each file
   of [modules] they lack, by its module, and each of theirs [modules] does
   not name. *)
let census ~modules texts =
  let lacked =
    List.filter_map
      (fun (file, source) ->
        if List.mem_assoc file texts then None
        else
          Some
            {
              Decode.file;
              pointer = "";
              message =
                Printf.sprintf "is written of %s, and is not printed" source;
            })
      modules
  and unnamed =
    List.filter_map
      (fun (file, _) ->
        if List.mem_assoc file modules then None
        else
          Some
            {
              Decode.file;
              pointer = "";
              message = "is written of no module the index lists";
            })
      texts
  in
  match lacked @ unnamed with [] -> Ok texts | errors -> Error errors

(* Each file the printer writes, as a path from the repository's root, and its
   text: each JSON file of specs/src printed from [spec], each OpenAPI
   document bundled of them, each case of the corpus from its model, and the
   event rules' types for Lean (Lean_types). Or each file two values are
   written to, each value [Repository.canonical] cannot spell, and what the
   census refuses: [modules] is each file the printer writes, from the root,
   and the module in definitions/ it is written of (Definitions.modules). *)
let texts ~modules (spec : Spec.t) (cases : Corpus.case list) =
  let values =
    List.map
      (fun (file, value) -> (Filename.concat Repository.specs file, value))
      (Spec.files spec)
    @ List.map
        (fun (case : Corpus.case) -> (Corpus.file case, Corpus.encode case))
        cases
  in
  let rec twice = function
    | (a, _) :: ((b, _) :: _ as rest) when a = b -> a :: twice rest
    | _ :: rest -> twice rest
    | [] -> []
  in
  match
    List.sort_uniq compare
      (twice (List.sort (fun (a, _) (b, _) -> compare a b) values))
  with
  | [] ->
      Result.bind (bundles spec) (fun bundles ->
          Result.bind
            (Repository.spelled (values @ bundles))
            (fun texts ->
              census ~modules
                (texts
                @ Lean_types.texts ~ids:spec.ids
                    ~schema_at:(Spec.schema_at spec) spec.tables.bus_registry
                    spec.tables.archivist_event_rules)))
  | files ->
      Error
        (List.map
           (fun file ->
             {
               Decode.file;
               pointer = "";
               message = "is the file of two values";
             })
           files)

let rec directories path =
  if not (Sys.file_exists path) then (
    directories (Filename.dirname path);
    Sys.mkdir path 0o755)

(* Writes each file the printer writes at the repository's [root], in a
   directory made for it where there is none, and gives its path; or writes
   nothing, and gives what [texts] refuses. *)
let write ~root ~modules spec cases =
  Result.map
    (List.map (fun (file, text) ->
         let path = Filename.concat root file in
         directories (Filename.dirname path);
         Out_channel.with_open_bin path (fun out ->
             Out_channel.output_string out text);
         file))
    (texts ~modules spec cases)
