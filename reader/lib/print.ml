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
