(* Each file the printer writes, as a path from the repository's root, and its
   text: each JSON file of specs/src printed from [spec], and each case of the
   corpus from its model. Or each value [Repository.canonical] cannot spell. *)
let texts (spec : Spec.t) (cases : Corpus.case list) =
  Repository.spelled
    (List.map
       (fun (file, value) -> (Filename.concat Repository.specs file, value))
       (Spec.files spec)
    @ List.map
        (fun (case : Corpus.case) -> (Corpus.file case, Corpus.encode case))
        cases)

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
