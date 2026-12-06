(* Protocol, from what definitions/ writes of it: Spec, lowered from every
   value the index lists, and each case of the corpus, lowered at its file. *)

let spec =
  Spec.lower ~gateway:Index.gateway ~archivist:Index.archivist
    ~path_items:Index.path_items ~parameters:Index.parameters
    ~responses:Index.responses ~schemas:Index.schemas Index.tables

let cases =
  List.map
    (fun placed ->
      let file, case = Author.lower placed in
      {
        Corpus.name = Filename.remove_extension (Filename.basename file);
        file;
        case;
        json = Corpus.Case.encode case;
      })
    Index.cases
