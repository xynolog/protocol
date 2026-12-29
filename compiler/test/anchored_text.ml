(* anchored_text.exe: an anchored text is a representation of its resource, and
   is added, stored, read and told of as one. So what Protocol prints names one
   by the words below, and has no route, channel, store or setting of its own
   for it. *)

let words =
  [
    (* The representation's role, media type and shape, and its upload. *)
    "anchored-text";
    "application/vnd.xynolog.anchored-text+json";
    "PageAnchoredText";
    "PageAnchoredTextExtracted";
    "PageAnchoredTextDeclined";
    "AnchoredTextFields";
    "AnchoredTextUpload";
    (* The Archivist's place for one, and its refusals of an upload. *)
    "anchoredText";
    "representation-anchored-text-type";
    "representation-not-an-anchored-text";
    "upload-anchored-text-type";
    "message-anchored-text-type";
    (* What a reader makes of one. *)
    "AnchoredText";
    "AnchoredTextAbsent";
    "AnchoredTextAnswer";
    "browse.resourceAnchoredText";
    "resourceAnchoredText";
    "unpackAnchoredText";
    "TextAnchoredTextCases";
    "anchored-text-cases";
    "anchored-text-read";
    "getAnchoredText";
    (* How a client adds one, and the case of its upload. *)
    "yield.anchoredText";
    "putAnchoredText";
    "PutAnchoredTextRequest";
    "put-anchored-text";
    "content-add-anchored-text";
    (* A job that yields one, what came of it, and how a client asks for it. *)
    "AnchoredTextJobParams";
    "AnchoredTextJobDone";
    "AnchoredTextMade";
    "yield.delegateAnchoredText";
    "delegateAnchoredText";
    (* Which one a point of the index was made from. *)
    "anchoredTextChecksum";
  ]

let naming =
  Re.compile
    (Re.Perl.re ~opts:[ `Caseless ]
       {|[\w.-]*(?:/vnd\.)?[\w.-]*anchored[-_.]?text[\w+-]*|})

(* A route's path is a name whole. *)
let names text =
  if String.starts_with ~prefix:"/" text && not (String.contains text '#') then
    if Re.execp naming text then [ text ] else []
  else if String.contains text ' ' then []
  else Re.matches naming text

let rec all : Yojson.Safe.t -> string list = function
  | `Assoc members ->
      List.concat_map (fun (key, value) -> names key @ all value) members
  | `List items -> List.concat_map all items
  | `String text -> names text
  | _ -> []

let () =
  match
    Result.map
      (List.concat_map (fun (file, text) ->
           if Filename.check_suffix file ".json" then
             List.map
               (fun name -> (name, file))
               (names file @ all (Yojson.Safe.from_string text))
           else []))
      (Result.bind Definitions.spec (fun spec ->
           Print.texts ~modules:Definitions.modules spec Definitions.cases))
  with
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1
  | Ok named ->
      let strangers =
        List.sort_uniq compare
          (List.filter (fun (name, _) -> not (List.mem name words)) named)
      in
      List.iter
        (fun (name, file) ->
          Printf.eprintf "%s: an anchored text is named %s\n" file name)
        strangers;
      List.iter
        (fun word ->
          if not (List.mem_assoc word named) then (
            Printf.eprintf "nothing names an anchored text %s\n" word;
            exit 1))
        words;
      if strangers <> [] then exit 1
