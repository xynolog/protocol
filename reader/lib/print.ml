(* Each file the printer writes, as a path from the repository's root, and its
   text: each JSON file of specs/src printed from [spec], and each case of the
   corpus from its model. Or each file two values are written to, and each
   value [Repository.canonical] cannot spell. *)
let texts (spec : Spec.t) (cases : Corpus.case list) =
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
  | [] -> Repository.spelled values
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

(* Each file at the repository's [root] whose text is not the printer's. *)
let unprinted ~root spec cases =
  match texts spec cases with
  | Error errors -> errors
  | Ok texts ->
      List.filter_map
        (fun (file, text) ->
          let path = Filename.concat root file in
          if not (Sys.file_exists path) then
            Some
              {
                Decode.file;
                pointer = "";
                message =
                  "the printer writes this file, and Protocol has none (make \
                   generate writes it)";
              }
          else if text = In_channel.with_open_bin path In_channel.input_all then
            None
          else
            Some
              {
                Decode.file;
                pointer = "";
                message =
                  "is not what the printer writes of definitions/ (make \
                   generate writes it)";
              })
        texts

let rec directories path =
  if not (Sys.file_exists path) then (
    directories (Filename.dirname path);
    Sys.mkdir path 0o755)

(* Writes each file the printer writes at the repository's [root], in a
   directory made for it where there is none, and gives its path. *)
let write ~root spec cases =
  Result.map
    (List.map (fun (file, text) ->
         let path = Filename.concat root file in
         directories (Filename.dirname path);
         Out_channel.with_open_bin path (fun out ->
             Out_channel.output_string out text);
         file))
    (texts spec cases)
