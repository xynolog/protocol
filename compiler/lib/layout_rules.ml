(* Every kind of file in a knowledge base's folder is in one list,
   archivist/layout.json, and every kind the Archivist makes of the record is in
   another, archivist/derived.json. What each says of a kind agrees with the rest
   of what it says.

   - Each part of a path in braces is one of its table's holes, and each hole
     is in a path.
   - A path says by what key it is sharded exactly where it has a shard.
   - No two kinds have one path.
   - A kind in the folder is under the folder's name, and has a schema exactly
     where its encoding holds a value.
   - The event files of each kind of stream are a kind of file, in the
     stream's directory, and no other kind of file is an event file.
   - What fills {eventFile} is what `eventFile` names a file. *)

module Layout = Tables.Archivist_layout
module Derived = Tables.Archivist_derived

let layout_file = "archivist/layout.json"
let derived_file = "archivist/derived.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

(* Each kind of file in the folder, by its name in the table. *)
let files (layout : Layout.t) =
  let ({
         project_file;
         knowledge_base;
         knowledge_index;
         inference;
         resource_events;
         vocabulary_events;
         principal_events;
         conversation_events;
         message;
         given_text;
         anchored_text;
       }
        : Layout.files) =
    layout.files
  in
  [
    ("projectFile", project_file);
    ("knowledgeBase", knowledge_base);
    ("knowledgeIndex", knowledge_index);
    ("inference", inference);
    ("resourceEvents", resource_events);
    ("vocabularyEvents", vocabulary_events);
    ("principalEvents", principal_events);
    ("conversationEvents", conversation_events);
    ("message", message);
    ("givenText", given_text);
    ("anchoredText", anchored_text);
  ]

(* Each kind of file the Archivist makes of the record. *)
let derived_files (derived : Derived.t) =
  let ({ view; entity_types; tag_schemas; profiles; storage_uri }
        : Derived.files) =
    derived.files
  in
  [
    ("view", view);
    ("entityTypes", entity_types);
    ("tagSchemas", tag_schemas);
    ("profiles", profiles);
    ("storageUri", storage_uri);
  ]

(* The directory of each kind of stream. *)
let directories (layout : Layout.t) =
  let ({ resource; vocabulary; principal; conversation } : Layout.streams) =
    layout.streams
  in
  [
    ("resource", resource.directory);
    ("vocabulary", vocabulary.directory);
    ("principal", principal.directory);
    ("conversation", conversation.directory);
  ]

(* The name of an event file, by its number. *)
let event_file_name (file : Layout.event_file) number =
  Path_template.filled file.name
    [ ("number", Printf.sprintf "%0*d" file.digits number) ]

let accepts ~valid holes name text =
  match List.assoc_opt name holes with
  | Some schema -> valid schema (`String text)
  | None -> false

(* Each kind of file in the folder that the file at [path], from the root of
   the working tree, is of, with what fills its holes: [valid] says whether a
   value is what a schema says. *)
let kinds_of ~valid (layout : Layout.t) path =
  let holes =
    List.map
      (fun (hole : Layout.path_hole) -> (hole.name, hole.schema))
      layout.holes
  in
  List.concat_map
    (fun (kind, (file : Layout.knowledge_base_file)) ->
      List.map
        (fun fill -> (kind, file, fill))
        (Path_template.readings ~accepts:(accepts ~valid holes) file.path path))
    (files layout)

(* The same of a file at [path] from the state directory. *)
let derived_kinds_of ~valid (derived : Derived.t) path =
  let holes =
    List.map
      (fun (hole : Derived.path_hole) -> (hole.name, hole.schema))
      derived.holes
  in
  List.concat_map
    (fun (kind, (file : Derived.derived_file)) ->
      List.map
        (fun fill -> (kind, file, fill))
        (Path_template.readings ~accepts:(accepts ~valid holes) file.path path))
    (derived_files derived)

let refusals ~valid (layout : Layout.t) (derived : Derived.t) =
  let found = ref [] in
  let refuse file pointer fmt =
    Printf.ksprintf
      (fun message -> found := { Decode.file; pointer; message } :: !found)
      fmt
  in
  (* Of one table: the path of each kind, whether it says by what key it is
     sharded, and the name of each hole. *)
  let paths table kinds holes =
    List.iter
      (fun (kind, path, sharded) ->
        let pointer = "/files" / kind in
        let used = Path_template.holes path in
        List.iter
          (fun hole ->
            if not (List.mem hole holes) then
              refuse table (pointer / "path")
                "has a {%s} in it, which /holes does not name" hole)
          used;
        (match (List.mem "shard" used, sharded) with
        | true, false ->
            refuse table pointer "has a shard in its path, and no shardedBy"
        | false, true ->
            refuse table (pointer / "shardedBy")
              "is the key of a shard, and the path has none"
        | true, true | false, false -> ());
        List.iter
          (fun (other, at, _) ->
            if other < kind && at = path then
              refuse table (pointer / "path") "is the path of %s too" other)
          kinds)
      kinds;
    List.iteri
      (fun i hole ->
        if
          not
            (List.exists
               (fun (_, path, _) -> List.mem hole (Path_template.holes path))
               kinds)
        then
          refuse table
            ("/holes" / string_of_int i / "name")
            "is {%s}, which no path has in it" hole)
      holes
  in
  let files = files layout in
  paths layout_file
    (List.map
       (fun (kind, (file : Layout.knowledge_base_file)) ->
         (kind, file.path, Option.is_some file.sharded_by))
       files)
    (List.map (fun (hole : Layout.path_hole) -> hole.name) layout.holes);
  paths derived_file
    (List.map
       (fun (kind, (file : Derived.derived_file)) ->
         (kind, file.path, Option.is_some file.sharded_by))
       (derived_files derived))
    (List.map (fun (hole : Derived.path_hole) -> hole.name) derived.holes);
  let directories = directories layout in
  let of_events directory = directory ^ "/{eventFile}" in
  List.iter
    (fun (kind, (file : Layout.knowledge_base_file)) ->
      let pointer = "/files" / kind in
      if not (String.starts_with ~prefix:(layout.folder ^ "/") file.path) then
        refuse layout_file (pointer / "path")
          "is not in the knowledge base's folder, %s" layout.folder;
      (match (file.encoding, file.schema) with
      | (Yaml | Json | Json_lines), None ->
          refuse layout_file pointer "holds a value, and has no schema"
      | (Text | Bytes), Some _ ->
          refuse layout_file (pointer / "schema")
            "is a value's, and the file holds none"
      | (Yaml | Json | Json_lines), Some _ | (Text | Bytes), None -> ());
      if
        List.mem "eventFile" (Path_template.holes file.path)
        && not
             (List.exists
                (fun (_, directory) -> of_events directory = file.path)
                directories)
      then
        refuse layout_file (pointer / "path")
          "is an event file's, and in no stream's directory")
    files;
  List.iter
    (fun (kind, directory) ->
      if
        not
          (List.exists
             (fun (_, (file : Layout.knowledge_base_file)) ->
               file.path = of_events directory)
             files)
      then
        refuse layout_file
          ("/streams" / kind / "directory")
          "holds no kind of file: none of /files is at %s" (of_events directory))
    directories;
  List.iteri
    (fun i (hole : Layout.path_hole) ->
      let first = event_file_name layout.event_file layout.event_file.first in
      if hole.name = "eventFile" && not (valid hole.schema (`String first)) then
        refuse layout_file
          ("/holes" / string_of_int i / "schema")
          "does not take %s, the first event file's name" first)
    layout.holes;
  List.rev !found
