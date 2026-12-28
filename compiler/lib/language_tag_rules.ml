(* locales/tag-cases.json states which language of locales/registry.json a tag
   names. Each case is worked out here as the table's comment says, so the
   codes the comment reads otherwise than as they stand are none of the
   registry's. *)

module Registry = Tables.Locales_registry
module T = Tables.Locales_tag_cases

let file = "locales/tag-cases.json"
let registry_file = "locales/registry.json"
let norwegian = "no"
let ways_to_write_norwegian = [ "nb"; "nn" ]
let chinese = "zh"
let writing_traditional_characters = [ "tw"; "hk"; "mo" ]

(* The subtags before any of one character. *)
let rec stated = function
  | subtag :: rest when String.length subtag > 1 -> subtag :: stated rest
  | _ -> []

let of_letters count subtag =
  String.length subtag = count
  && String.for_all (function 'a' .. 'z' -> true | _ -> false) subtag

let in_traditional_characters subtags =
  let subtags = stated subtags in
  match List.find_opt (of_letters 4) subtags with
  | Some script -> script = "hant"
  | None -> (
      match List.find_opt (of_letters 2) subtags with
      | Some region -> List.mem region writing_traditional_characters
      | None -> false)

let read codes tag =
  let subtags = String.split_on_char '-' (String.lowercase_ascii tag) in
  let first = List.hd subtags in
  let language =
    if List.mem first ways_to_write_norwegian then norwegian else first
  in
  if List.mem language codes then
    ( Some language,
      language = chinese && in_traditional_characters (List.tl subtags) )
  else (None, false)

let shown (language, traditional) =
  Option.value language ~default:"none of the registry's"
  ^ if traditional then ", in traditional characters" else ""

let refusals (registry : Registry.t) (table : T.t) =
  let codes =
    List.map (fun (l : Registry.locales_item) -> l.code) registry.locales
  in
  let unread =
    List.concat
      (List.mapi
         (fun i code ->
           if List.mem code ways_to_write_norwegian then
             [
               {
                 Decode.file = registry_file;
                 pointer = Printf.sprintf "/locales/%d/code" i;
                 message =
                   Printf.sprintf "is %s, which %s reads as %s" code file
                     norwegian;
               };
             ]
           else [])
         codes)
  in
  let differing =
    List.concat
      (List.mapi
         (fun i ({ tag; language; traditional_chinese; _ } : T.cases_item) ->
           let found = read codes tag
           and said = (language, traditional_chinese) in
           if found = said then []
           else
             [
               {
                 Decode.file;
                 pointer = Printf.sprintf "/cases/%d" i;
                 message =
                   Printf.sprintf
                     "is %s by the table's comment, where the case says %s"
                     (shown found) (shown said);
               };
             ])
         table.cases)
  in
  unread @ differing
