(* Each case of archivist/example-cases.json is a whole knowledge base, small
   and invented, and what its record adds up to. It is held to the lists of the
   kinds of file (archivist/layout.json, archivist/derived.json) both ways:
   whatever is in it is of a kind they list, and whatever they list is in it.

   - Each of `files` is of one kind and no other, each of `derived` too, and
     each kind has a file here. No two files are at one path.
   - A file's text is of its kind's encoding, and what it reads as is what the
     kind's schema says. The value of one that is YAML is beside it, and is what
     its text is printed from (Yaml_text).
   - Each line of an event file is a recorded event, with the payload its
     channel's has, numbered by its line; and each recorded event of
     bus/registry.json is here.
   - The profiles are in the order of the DIDs' bytes.
   - None of `content` is in the knowledge base's folder.
   - Each of `conversations` is a Conversation, and each of its runs a
     ConversationRunDetail.

   What needs a checksum or a shard is not held here, since the compiler has no
   SHA-256: the conformance harness holds it (knowledge_base_folder.ml). *)

module Example = Tables.Archivist_example_cases
module Layout = Tables.Archivist_layout
module R = Tables.Bus_registry

let file = "archivist/example-cases.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

let refusals_of ~ids ~codes ~schema_at (tables : Tables.t) case
    (example : Example.cases_item) =
  let at list i = case / list / string_of_int i in
  let layout = tables.archivist_layout and derived = tables.archivist_derived in
  let errors schema value = Validate.errors ids ~codes schema_at schema value in
  let valid schema value = errors schema value "" = [] in
  let found = ref [] in
  let add refusals = found := List.rev_append refusals !found in
  let refuse pointer fmt =
    Printf.ksprintf
      (fun message -> add [ { Decode.file; pointer; message } ])
      fmt
  in
  let holds pointer what schema value =
    List.iter
      (fun (within, why) ->
        refuse pointer "is not as %s has it: %s" what
          (if within = "" then why else within ^ " " ^ why))
      (errors schema value "")
  in
  (* The one kind a file is of, by the kinds it may be read as. *)
  let one_kind pointer table = function
    | [ (kind, file, _) ] -> Some (kind, file)
    | [] ->
        refuse (pointer / "path") "is of no kind %s lists" table;
        None
    | kinds ->
        refuse (pointer / "path") "is of more than one kind %s lists: %s" table
          (String.concat ", "
             (List.sort_uniq compare
                (List.map (fun (kind, _, _) -> kind) kinds)));
        None
  in
  let each_kind_in list table kinds present =
    List.iter
      (fun (kind, _) ->
        if not (List.mem kind present) then
          refuse (case / list) "has no %s, a kind %s lists" kind table)
      kinds
  in
  let once list paths =
    List.iteri
      (fun i path ->
        if List.mem path (List.filteri (fun j _ -> j < i) paths) then
          refuse (at list i / "path") "is another's too")
      paths
  in
  let types = ref [] in
  let json pointer text =
    match Yojson.Safe.from_string text with
    | value -> Some value
    | exception Yojson.Json_error why ->
        refuse pointer "is no JSON: %s" why;
        None
  in
  let events pointer schema text =
    (match String.ends_with ~suffix:"\n" text with
    | true -> ()
    | false -> refuse pointer "does not end with a newline");
    List.iteri
      (fun i line ->
        let what = Printf.sprintf "line %d" (i + 1) in
        Option.iter
          (fun event ->
            let own path = Decode.at_pointer path event in
            holds (pointer / what) "the kind's schema" schema event;
            add
              (Followed_rules.unrecorded ~ids ~codes ~schema_at
                 tables.bus_registry file (pointer / what) event);
            if Yojson.Safe.to_string event <> line then
              refuse pointer "%s is not compact JSON" what;
            if own "/metadata/sequenceNumber" <> Some (`Int (i + 1)) then
              refuse pointer "%s is not numbered %d" what (i + 1);
            match own "/type" with
            | Some (`String type_) -> types := type_ :: !types
            | _ -> ())
          (json pointer line))
      (List.filter (( <> ) "") (String.split_on_char '\n' text))
  in
  let kinds =
    List.concat
      (List.mapi
         (fun i (given : Example.files_item) ->
           let pointer = at "files" i in
           match
             one_kind pointer Layout_rules.layout_file
               (Layout_rules.kinds_of ~valid layout given.path)
           with
           | None -> []
           | Some (kind, (listed : Layout.knowledge_base_file)) ->
               (match (listed.encoding, given.value, listed.schema) with
               | Yaml, Some value, Some schema ->
                   holds (pointer / "value") kind schema value;
                   if Yaml_text.of_json value <> given.text then
                     refuse (pointer / "text") "is not its value, as YAML"
               | Yaml, None, _ ->
                   refuse pointer "is YAML, and does not say what it reads as"
               | (Json | Json_lines | Text | Bytes), Some _, _ ->
                   refuse (pointer / "value")
                     "is said of a file that is no YAML"
               | Json, None, Some schema ->
                   Option.iter
                     (holds (pointer / "text") kind schema)
                     (json (pointer / "text") given.text)
               | Json_lines, None, Some schema ->
                   events (pointer / "text") schema given.text
               | (Text | Bytes), None, _ | (Yaml | Json | Json_lines), _, None
                 ->
                   ());
               [ kind ])
         example.files)
  in
  each_kind_in "files" Layout_rules.layout_file
    (Layout_rules.files layout)
    kinds;
  once "files" (List.map (fun (f : Example.files_item) -> f.path) example.files);
  let derived_kinds =
    List.concat
      (List.mapi
         (fun i (given : Example.derived_item) ->
           let pointer = at "derived" i in
           match
             one_kind pointer Layout_rules.derived_file
               (Layout_rules.derived_kinds_of ~valid derived given.path)
           with
           | None -> []
           | Some (kind, (listed : Tables.Archivist_derived.derived_file)) ->
               holds (pointer / "value") kind listed.schema given.value;
               (match Decode.at_pointer "/profiles" given.value with
               | Some (`Assoc profiles)
                 when List.sort compare (List.map fst profiles)
                      <> List.map fst profiles ->
                   refuse
                     (pointer / "value" / "profiles")
                     "are not in the order of the DIDs' bytes"
               | _ -> ());
               [ kind ])
         example.derived)
  in
  each_kind_in "derived" Layout_rules.derived_file
    (Layout_rules.derived_files derived)
    derived_kinds;
  once "derived"
    (List.map (fun (f : Example.derived_item) -> f.path) example.derived);
  List.iter
    (function
      | R.Stored_event { event; _ } when not (List.mem event !types) ->
          refuse (case / "files") "has no %s, which bus/registry.json records"
            event
      | _ -> ())
    tables.bus_registry.channels;
  List.iteri
    (fun i (given : Example.content_item) ->
      if String.starts_with ~prefix:(layout.folder ^ "/") given.path then
        refuse
          (at "content" i / "path")
          "is in the knowledge base's folder, and not in /files")
    example.content;
  let component name =
    let file = "components/schemas/" ^ name ^ ".json" in
    match schema_at { Validate.file; pointer = "" } with
    | Some schema -> fun pointer value -> holds pointer name schema value
    | None -> fun pointer _ -> refuse pointer "%s is no component" name
  in
  List.iteri
    (fun i (given : Example.conversations_item) ->
      let pointer = at "conversations" i in
      component "Conversation" (pointer / "conversation") given.conversation;
      List.iteri
        (fun j run ->
          component "ConversationRunDetail"
            (pointer / "runs" / string_of_int j)
            run)
        given.runs)
    example.conversations;
  once "content"
    (List.map (fun (f : Example.content_item) -> f.path) example.content);
  List.rev !found

let refusals ~ids ~codes ~schema_at (tables : Tables.t) =
  List.concat
    (List.mapi
       (fun i case ->
         refusals_of ~ids ~codes ~schema_at tables
           ("" / "cases" / string_of_int i)
           case)
       tables.archivist_example_cases.cases)
