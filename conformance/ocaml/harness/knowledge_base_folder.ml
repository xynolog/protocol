(* The files of a knowledge base's folder, each held to the one kind that
   definitions/tables/archivist/layout.ml lists it as; and every checksum, shard
   and id in definitions/tables/archivist/example_cases.ml, worked out: the
   compiler has no SHA-256 to hold them by. *)

open Xynolog_protocol
module A = Archivist_world
module Layout = Tables.Archivist_layout
module Example = Tables.Archivist_example_cases

(* The kind of the file at [path] of [text]: the one the layout lists it as, by
   its path, and held to what the layout says such a file is. A YAML document is
   held to its path alone: the harness reads no YAML. *)
let kind_of (path, text) =
  let fail fmt = Printf.ksprintf (fun why -> failwith (path ^ " " ^ why)) fmt in
  let kind, (file : Layout.knowledge_base_file), fill =
    match A.kinds_of path with
    | [ found ] -> found
    | [] -> fail "is of no kind the layout lists"
    | several ->
        fail "is of more than one kind the layout lists: %s"
          (String.concat ", " (List.map (fun (kind, _, _) -> kind) several))
  in
  let filled hole = List.assoc hole fill in
  (match file.encoding with
  | Yaml | Bytes -> ()
  | Text ->
      if not (String.is_valid_utf_8 text) then fail "is no text in UTF-8";
      if filled "contentChecksum" <> A.sha256 text then
        fail "is not named by its own checksum"
  | Json -> (
      match
        Protocol.refusals (A.schema_of_kind file) (Yojson.Safe.from_string text)
      with
      | [] -> ()
      | refusals ->
          fail "is not as its schema says: %s" (String.concat "; " refusals))
  | Json_lines ->
      if text <> "" && not (String.ends_with ~suffix:"\n" text) then
        fail "does not end with a newline";
      List.iter
        (fun line ->
          let stream = A.stream_of (Yojson.Safe.from_string line) in
          ignore (A.stored_event stream line : Yojson.Safe.t);
          if A.directory_of stream <> Filename.dirname path then
            fail "holds an event of the stream %s, which is in %s"
              (A.stream_name stream) (A.directory_of stream))
        (List.filter (( <> ) "") (String.split_on_char '\n' text)));
  let sharded key =
    if A.shard_of key <> filled "shard" then
      fail "is not in the shard of %s, %s" key (A.shard_of key)
  in
  (match file.sharded_by with
  | Some Resource_id -> sharded (filled "resourceId")
  | Some Conversation_id -> sharded (filled "conversationId")
  (* Its events say whose they are, and each was held to its directory. *)
  | Some Principal_did | None -> ());
  kind

(* The kind of the derived file at [path]: the one derived.ml lists it as. *)
let derived_kind_of path =
  match Layout_rules.derived_kinds_of ~valid:A.valid (A.derived ()) path with
  | [ (kind, _, _) ] -> kind
  | kinds ->
      failwith
        (Printf.sprintf "%s is of %d kinds of derived file" path
           (List.length kinds))

(* The files in the folder of the knowledge base of [t], by their paths from the
   root of its working tree. *)
let files (t : A.t) =
  let folder = (A.layout ()).folder in
  List.map
    (fun (name, text) -> (folder ^ "/" ^ name, text))
    (A.files_under (Filename.concat t.dirs.root folder))

(* ── The example ─────────────────────────────────────────────────────── *)

let example () =
  match (Protocol.tables ()).archivist_example_cases.cases with
  | [ example ] -> example
  | cases ->
      failwith
        (Printf.sprintf
           "definitions/tables/archivist/example_cases.ml has %d cases, and \
            the suite starts an Archivist on one"
           (List.length cases))

(* The files of [example], those in its folder first. *)
let files_of (example : Example.cases_item) =
  List.map (fun (f : Example.files_item) -> (f.path, f.text)) example.files
  @ List.map
      (fun (f : Example.content_item) -> (f.path, f.text))
      example.content

(* Each representation within [json], wherever it is: what has a checksum and a
   place. *)
let rec representations : Yojson.Safe.t -> Yojson.Safe.t list = function
  | `Assoc members as json ->
      (if
         List.mem_assoc "checksum" members
         && List.mem_assoc "storageUri" members
       then [ json ]
       else [])
      @ List.concat_map (fun (_, value) -> representations value) members
  | `List items -> List.concat_map representations items
  | _ -> []

(* Every checksum, shard and id in [example] is the one it should be. *)
let hold_example (example : Example.cases_item) =
  let files = files_of example in
  let at = "definitions/tables/archivist/example_cases.ml: " in
  List.iter
    (fun (f : Example.files_item) ->
      match kind_of (f.path, f.text) with
      | (_ : string) -> ()
      | exception Failure why -> failwith (at ^ why))
    example.files;
  List.iter
    (fun (f : Example.derived_item) ->
      let derived = (A.derived ()).files in
      let string name = A.string_member name f.value in
      let expected =
        match derived_kind_of f.path with
        | "view" ->
            let id = A.string_member "@id" (Check.at f.value [ "resource" ]) in
            A.placed derived.view.path ~key:id [ ("resourceId", id) ]
        | "storageUri" ->
            let uri = string "uri" in
            A.placed derived.storage_uri.path ~key:uri
              [ ("uriHash", A.sha256 uri) ]
        | _ -> f.path
      in
      Check.equal
        (at ^ "where a derived file is")
        (`String expected) (`String f.path);
      List.iter
        (fun representation ->
          let uri = A.string_member "storageUri" representation in
          let path = String.sub uri 7 (String.length uri - 7) in
          match List.assoc_opt path files with
          | None -> failwith (at ^ "it has no file at " ^ uri)
          | Some text ->
              Check.matching
                (at ^ "what a view says of the file at " ^ uri)
                [
                  ("checksum", `String (A.sha256 text));
                  ("byteSize", `Int (String.length text));
                ]
                representation)
        (representations f.value))
    example.derived;
  List.iter
    (fun (c : Example.conversations_item) ->
      let id = A.string_member "conversationId" c.conversation in
      List.iter
        (fun turn ->
          let named =
            Yojson.Safe.to_string
              (`List [ `String id; Check.at turn [ "turnId" ] ])
          in
          Check.equal
            (at ^ "the resource a turn's message is")
            (`String (String.sub (A.sha256 named) 0 32))
            (Check.at turn [ "message"; "resourceId" ]))
        (Check.list c.conversation [ "turns" ]))
    example.conversations

let example_checked = lazy (hold_example (example ()))
