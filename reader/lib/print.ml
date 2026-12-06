(* Protocol printed from the model: each JSON file of specs/src, as a path
   from it, and the value the file holds. [Repository.canonical] spells a
   value as its file's text. *)

let files (spec : Spec.t) =
  let each encode = List.map (fun (file, value) -> (file, encode value)) in
  List.sort
    (fun (a, _) (b, _) -> compare a b)
    ([
       ("openapi.json", Openapi.encode_document spec.gateway);
       ("archivist/openapi.json", Openapi.encode_document spec.archivist);
     ]
    @ each Openapi.encode_path_item spec.path_items
    @ each Openapi.encode_parameter spec.parameters
    @ each Openapi.encode_response spec.responses
    @ each Schema.encode spec.schemas
    @ Tables.encode spec.tables)

(* Each file the printer writes, as a path from the repository's root, and its
   text: each JSON file of specs/src printed from [spec], and each case of the
   corpus from its model. Or each value [Repository.canonical] cannot spell. *)
let texts (spec : Spec.t) (cases : Corpus.case list) =
  let unspellable file what =
    {
      Decode.file;
      pointer = "";
      message = Printf.sprintf "holds %s, which the printer cannot spell" what;
    }
  in
  let spelled (file, value) rest =
    match (Repository.canonical value, rest) with
    | Ok text, Ok others -> Ok ((file, text) :: others)
    | Ok _, Error errors -> Error errors
    | Error what, Ok _ -> Error [ unspellable file what ]
    | Error what, Error errors -> Error (unspellable file what :: errors)
  in
  List.fold_right spelled
    (List.map
       (fun (file, value) -> (Filename.concat Repository.specs file, value))
       (files spec)
    @ List.map
        (fun (case : Corpus.case) -> (case.file, Corpus.encode case))
        cases)
    (Ok [])

(* Each file at the repository's [root] whose text is not the printer's. *)
let unprinted ~root spec cases =
  match texts spec cases with
  | Error errors -> errors
  | Ok texts ->
      List.filter_map
        (fun (file, text) ->
          if
            text
            = In_channel.with_open_bin
                (Filename.concat root file)
                In_channel.input_all
          then None
          else
            Some
              {
                Decode.file;
                pointer = "";
                message =
                  "is not as the printer writes it: its value may be right, \
                   and its members' order or its spelling is not (make \
                   generate writes it)";
              })
        texts

(* Writes each file the printer writes at the repository's [root], and gives
   its path. *)
let write ~root spec cases =
  Result.map
    (List.map (fun (file, text) ->
         Out_channel.with_open_bin (Filename.concat root file) (fun out ->
             Out_channel.output_string out text);
         file))
    (texts spec cases)
