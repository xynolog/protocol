(* Protocol, from what definitions/ writes of it: Spec, lowered from every
   value the index lists, and each case of the corpus, lowered at its file,
   in its files' order. *)

let spec =
  Spec.lower ~gateway:Index.gateway ~archivist:Index.archivist
    ~path_items:Index.path_items ~parameters:Index.parameters
    ~responses:Index.responses ~schemas:Index.schemas Index.tables

let cases =
  List.sort (fun a b -> compare (Corpus.file a) (Corpus.file b))
  @@ List.map
       (fun placed ->
         match Author.place placed with
         | Places.Case (layer, name) ->
             let case = snd (Author.lower placed) in
             { Corpus.layer; name; case; json = Corpus.Case.encode case }
         | place -> invalid_arg (Places.file place ^ " is no case of the corpus"))
       Index.cases
