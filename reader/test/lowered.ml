(* lowered.exe SPECS: every JSON file of SPECS, a specs/src, is a value Author
   places where the file is, and lowered there it is what the reader read of
   the file. Each file is read again as though written in another file beside
   it and deeper within it, so each reference it holds is written somewhere
   else; lowered at its place, each must be written where the file writes it,
   as the reader read it. Spec, lowered from them all, is the Spec the reader
   read. *)

let failures = ref 0

let fail fmt =
  Printf.ksprintf
    (fun message ->
      incr failures;
      prerr_endline message)
    fmt

let specs =
  match Sys.argv with
  | [| _; specs |] -> specs
  | _ ->
      prerr_endline "usage: lowered.exe SPECS";
      exit 2

let spec =
  match Spec.load specs with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

(* [file]'s [json], read as though written in a sibling file, under a member. *)
let moved file json decoder =
  Decode.run ~file:(file ^ "~")
    (`Assoc [ ("moved", json) ])
    (Decode.obj (fun o -> Decode.required o "moved" decoder))

let gateway = ref None
let archivist = ref None
let path_items = ref []
let parameters = ref []
let responses = ref []
let schemas = ref []

(* [file], read moved and placed by [author], lowered: the reader's [read]. *)
let lowered file json decoder author read collect =
  match moved file json decoder with
  | Error e ->
      fail "%s: read moved, it is refused: %s" file (Decode.error_to_string e)
  | Ok (value, _) -> (
      let placed = author value in
      collect placed;
      match read with
      | None -> fail "%s: the reader read nothing of it" file
      | Some read ->
          if Author.lower placed <> (file, read) then
            fail "%s: lowered at its place, it is not what the reader read" file
      )

let push list placed = list := placed :: !list

let () =
  List.iter
    (fun file ->
      match Places.of_file ~tables:spec.table_files file with
      | None -> fail "%s: Author has no place for it" file
      | Some place when Places.file place <> file ->
          fail "%s: placed at %s" file (Places.file place)
      | Some place -> (
          let json = Yojson.Safe.from_file (Filename.concat specs file) in
          let lowered decoder author read collect =
            lowered file json decoder author read collect
          in
          match place with
          | Document document ->
              let read, into =
                match document with
                | Gateway -> (spec.gateway, gateway)
                | Archivist -> (spec.archivist, archivist)
              in
              lowered Openapi.document (Author.document document) (Some read)
                (fun placed -> into := Some placed)
          | Path_item (document, name) ->
              lowered Openapi.path_item
                (Author.path_item document name)
                (List.assoc_opt file spec.path_items)
                (push path_items)
          | Parameter (document, name) ->
              lowered Openapi.parameter
                (Author.parameter document name)
                (List.assoc_opt file spec.parameters)
                (push parameters)
          | Response (document, name) ->
              lowered Openapi.response
                (Author.response document name)
                (List.assoc_opt file spec.responses)
                (push responses)
          | Schema_file (directory, name) ->
              lowered Schema.decode
                (Author.schema_file directory name)
                (List.assoc_opt file spec.schemas)
                (push schemas)
          | Table_schema (area, stem) ->
              lowered Schema.decode
                (Author.table_schema area stem)
                (List.assoc_opt file spec.schemas)
                (push schemas)
          | Table _ -> ()
          | Case _ -> fail "%s: placed as a corpus case" file))
    (Places.json_files specs "")

(* Every table, read moved and lowered at its file: the reader's tables. *)
let tables =
  match
    Tables.load
      {
        table =
          (fun file decoder ->
            match Decode.parse_file ~root:specs file with
            | Error e -> Error [ e ]
            | Ok json -> (
                match moved file json decoder with
                | Ok (value, _) -> Ok value
                | Error e -> Error [ e ]));
      }
  with
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      fail "the tables, read moved, are refused";
      spec.tables
  | Ok moved ->
      let stamped = Tables.stamp Author.lowering moved in
      if stamped <> spec.tables then
        fail "the tables, lowered at their files, are not what the reader read";
      stamped

let () =
  match (!gateway, !archivist) with
  | None, _ | _, None -> fail "no document lowered"
  | Some gateway, Some archivist -> (
      match
        Spec.lower ~gateway ~archivist ~path_items:!path_items
          ~parameters:!parameters ~responses:!responses ~schemas:!schemas tables
      with
      | Error errors ->
          List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
          fail "Spec, lowered, is refused"
      | Ok lowered ->
          let same what a b =
            if a <> b then
              fail "%s: lowered, it is not what the reader read" what
          in
          same "the gateway's document" lowered.gateway spec.gateway;
          same "Archivist's document" lowered.archivist spec.archivist;
          same "the path items" lowered.path_items spec.path_items;
          same "the parameters" lowered.parameters spec.parameters;
          same "the responses" lowered.responses spec.responses;
          same "the JSON Schemas" lowered.schemas spec.schemas;
          same "the services' schemas" lowered.services spec.services;
          same "the tables" lowered.tables spec.tables;
          same "the table files" lowered.table_files spec.table_files;
          List.iter
            (fun (name, _) ->
              same ("the codes of " ^ name) (lowered.codes name)
                (spec.codes name))
            (Codes_rules.vocabularies
               (List.assoc Codes_rules.table (Tables.encode spec.tables)));
          List.iter
            (fun (file, (schema : Schema.t)) ->
              match schema with
              | Schema { id = Some id; _ } ->
                  let named ids =
                    Decode.names ids { target = id; file; pointer = "" }
                  in
                  same ("the file of " ^ id) (named lowered.ids)
                    (named spec.ids)
              | _ -> ())
            spec.schemas)

let () =
  if !failures > 0 then (
    Printf.eprintf "%d failures\n" !failures;
    exit 1)
