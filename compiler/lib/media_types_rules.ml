(* What media-types/registry.json holds that its schema cannot state: each
   row's `render`, `anchoring` and `textSource` is a word of that vocabulary,
   and a type that can be annotated has a viewer to annotate it in. *)

module R = Tables.Media_types_registry

let file = "media-types/registry.json"

let refusals (table : R.t) =
  List.concat
    (List.mapi
       (fun i (row : R.media_types_item) ->
         let refuse member message =
           {
             Decode.file;
             pointer = Printf.sprintf "/mediaTypes/%d/%s" i member;
             message;
           }
         in
         List.filter_map
           (fun (member, word, words) ->
             if List.mem word words then None
             else
               Some
                 (refuse member
                    (Printf.sprintf "is %S, which the table's %s does not have"
                       word member)))
           [
             ("render", row.render, table.render);
             ("anchoring", row.anchoring, table.anchoring);
             ("textSource", row.text_source, table.text_source);
           ]
         @
         if row.anchoring <> "none" && row.render = "none" then
           [
             refuse "anchoring"
               (Printf.sprintf
                  "is %S, and %s has no viewer to annotate it in: its render \
                   is none"
                  row.anchoring row.media_type);
           ]
         else [])
       table.media_types)
