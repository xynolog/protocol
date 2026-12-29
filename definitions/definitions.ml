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

(* Each file the printer writes, from the repository's root, and the module
   in definitions/ it is written of, from there too: each value's file, by
   the module the index lists it of, each OpenAPI document's bundle, by its
   document's, and the types for Lean, by the registry's of the events. *)
let modules =
  let written =
    List.map
      (fun (source, place) ->
        let file = Places.file place in
        match place with
        | Places.Case _ -> (file, source)
        | _ -> (Filename.concat Repository.specs file, source))
      Index.sources
  in
  let beside file =
    List.assoc (Filename.concat Repository.specs file) written
  in
  written
  @ List.map
      (fun (document, bundled) -> (bundled, beside document))
      Bundle.documents
  @ List.map
      (fun file -> (file, beside Registry_rules.file))
      [ Lean_types.schemas; Lean_types.events; Lean_types.steward ]
