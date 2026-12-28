(* What a knowledge base's folder is called is written in one place, the module
   the layout is written of (definitions/tables/archivist/layout.ml): each other
   file of the repository takes the name from the layout, or says "the knowledge
   base's folder". *)

let table = Filename.concat Repository.specs "archivist/layout.json"

(* [name], where it is a whole part of a path. *)
let written name =
  let word = [ Re.rg 'a' 'z'; Re.rg 'A' 'Z'; Re.digit; Re.char '_' ] in
  Re.compile
    (Re.seq
       [
         Re.alt [ Re.start; Re.compl word ];
         Re.str name;
         Re.alt [ Re.stop; Re.compl (Re.char '-' :: word) ];
       ])

(* Each file under [root], a hidden one too, that writes the folder's name of
   [layout], or is in a directory of that name, but one the printer writes; and
   the layout's module where it does not write it once.
   [modules] is each file the printer writes, and the module it is written of
   (Definitions.modules). *)
let refusals ~root ~modules (layout : Tables.Archivist_layout.t) =
  let owner = List.assoc table modules in
  let name = written layout.folder in
  let times file =
    List.length
      (Re.all name
         (In_channel.with_open_bin
            (Filename.concat root file)
            In_channel.input_all))
  in
  List.filter_map
    (fun file ->
      let refusal message = Some { Decode.file; pointer = ""; message } in
      match times file with
      | 1 when file = owner -> None
      | n when file = owner ->
          refusal
            (Printf.sprintf
               "writes the name of a knowledge base's folder, %S, %d times, \
                and not once"
               layout.folder n)
      | 0 when not (Re.execp name file) -> None
      | _ ->
          refusal
            (Printf.sprintf
               "writes the name of a knowledge base's folder, %S, or is under \
                it, and the name is written in %s alone"
               layout.folder owner))
    (List.filter
       (fun file -> not (List.mem_assoc file modules))
       (Links.files ~passed_over:(String.equal ".git") root ""))
