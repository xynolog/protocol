(* Protocol's model ([t]): what it says that Protocol does not ([refusals]),
   and what of the directory of the fixtures is not as
   smelter/extraction-cases.json names it ([fixtures]). A file of specs/src is
   one of:
   - the two OpenAPI documents (specs/README.md: "the gateway and Archivist
     OpenAPI documents");
   - a path item, which a document's "paths" names, its file named by its
     operationId;
   - a response, which a document's components or an operation names, its
     file its name in PascalCase, as a schema's is;
   - a table, each of which the model names here and types in Tables;
   - a JSON Schema: every other JSON file.
   Any other file is refused, and every "$ref" must name a file of the kind
   its place calls for. *)

let ( let+ ) result f = Result.map f result

let ( and+ ) a b =
  match (a, b) with
  | Ok a, Ok b -> Ok (a, b)
  | Error e, Ok _ | Ok _, Error e -> Error e
  | Error a, Error b -> Error (a @ b)

let ( let* ) = Result.bind

let all results =
  List.fold_right
    (fun result rest ->
      let+ value = result and+ values = rest in
      value :: values)
    results (Ok [])

(* No refusal, or the refusals given. *)
let unrefused = function [] -> Ok () | errors -> Error errors

type t = {
  gateway : Openapi.document;
  archivist : Openapi.document;
  path_items : (string * Openapi.path_item) list;
  parameters : (string * Openapi.parameter) list;
  responses : (string * Openapi.response) list;
  schemas : (string * Schema.t) list;
  services : string list;
      (** The services' schemas ([Places.service_schemas]), as paths from
          specs/src. *)
  tables : Tables.t;
  table_files : string list;
  codes : Validate.codes;
      (** errors/codes.json's vocabularies' codes, by name ([Codes_rules]). *)
  ids : Decode.ids;  (** Each schema's [$id], and its file. *)
}

type kind = Document | Path_item | Parameter | Response | Table | Schema_file

let kind_name = function
  | Document -> "an OpenAPI document"
  | Path_item -> "a path item"
  | Parameter -> "a parameter"
  | Response -> "a response"
  | Table -> "a table"
  | Schema_file -> "a JSON Schema"

let refusal file pointer message = { Decode.file; pointer; message }

let refused_at (reference : Decode.reference) message =
  refusal reference.file reference.pointer message

let operations (item : Openapi.path_item) =
  List.filter_map Fun.id [ item.get; item.put; item.post ]

let kebab name =
  let spelled = Buffer.create (String.length name + 8) in
  String.iteri
    (fun i c ->
      if i > 0 && c >= 'A' && c <= 'Z' then Buffer.add_char spelled '-';
      Buffer.add_char spelled (Char.lowercase_ascii c))
    name;
  Buffer.contents spelled

(* D5: a path item's file is named by its operation's operationId, in kebab
   case; one of several operations by the name their operationIds share after
   each one's verb, as getResourceAnchoredText and putResourceAnchoredText
   share resource-anchored-text. *)
let path_item_name item =
  let without_verb name =
    match String.index_opt name '-' with
    | Some i -> Some (String.sub name (i + 1) (String.length name - i - 1))
    | None -> None
  in
  match
    List.map
      (fun (operation : Openapi.operation) -> kebab operation.operation_id)
      (operations item)
  with
  | [ name ] -> Some name
  | names -> (
      match List.sort_uniq compare (List.map without_verb names) with
      | [ Some shared ] -> Some shared
      | _ -> None)

let operation_responses item =
  List.concat_map
    (fun (operation : Openapi.operation) ->
      List.filter_map
        (function
          | _, Openapi.Ref reference -> Some reference
          | _, Openapi.Inline _ -> None)
        operation.responses)
    (operations item)

let operation_parameters item =
  List.concat_map
    (fun (operation : Openapi.operation) ->
      List.filter_map
        (function
          | Openapi.Ref reference -> Some reference | Openapi.Inline _ -> None)
        (Option.value operation.parameters ~default:[]))
    (operations item)

let component_parameters (document : Openapi.document) =
  match document.components.parameters with
  | None -> []
  | Some parameters -> List.map snd parameters

let component_responses (document : Openapi.document) =
  match document.components.responses with
  | None -> []
  | Some responses -> List.map snd responses

(* The files the references name that Protocol has; a reference naming one it
   does not have is refused where it is written. *)
let named_files ids files references =
  List.sort_uniq compare
    (List.filter_map (fun r -> Option.map fst (Decode.names ids r)) references)
  |> List.filter (fun file -> List.mem file files)

let same (a : Decode.reference) (b : Decode.reference) =
  a.file = b.file && a.pointer = b.pointer

(* Where a file states [$id] or [$schema]: each place but a schema file's
   root, which states both, its [$id] its name under [Decode.base]. Another
   file's decoder refuses either at its root, as a member it does not know. *)
let identity kind file (json : Yojson.Safe.t) =
  let rec walk pointer (json : Yojson.Safe.t) =
    match json with
    | `Assoc members ->
        List.concat_map
          (fun (key, value) ->
            (if (key = "$id" || key = "$schema") && pointer <> "" then
               [
                 refusal file pointer
                   (Printf.sprintf
                      "states %s, which only a JSON Schema's file states, at \
                       its root"
                      key);
               ]
             else [])
            @ walk (pointer ^ "/" ^ Decode.escape key) value)
          members
    | `List items ->
        List.concat
          (List.mapi
             (fun i item -> walk (pointer ^ "/" ^ string_of_int i) item)
             items)
    | _ -> []
  in
  let root =
    match (kind, json) with
    | Schema_file, `Assoc members -> (
        let id = Decode.base ^ Filename.basename file in
        (match List.assoc_opt "$schema" members with
          | Some _ -> []
          | None ->
              [
                refusal file ""
                  ("states no $schema: a JSON Schema states " ^ Decode.dialect);
              ])
        @
        match List.assoc_opt "$id" members with
        | Some (`String stated) when stated = id -> []
        | Some stated ->
            [
              refusal file "/$id"
                (Printf.sprintf
                   "is %s, and a JSON Schema's $id is its name under %s: %s"
                   (Yojson.Safe.to_string stated)
                   Decode.base id);
            ]
        | None -> [ refusal file "" ("states no $id: its $id is " ^ id) ])
    | _ -> []
  in
  root @ walk "" json

(* Where a discriminator's mapping, in [file], names what is not a JSON
   Schema's [$id]. *)
let mappings ids file (json : Yojson.Safe.t) =
  let rec walk pointer (json : Yojson.Safe.t) =
    match json with
    | `Assoc members ->
        (match List.assoc_opt "discriminator" members with
          | Some (`Assoc discriminator)
            when List.mem_assoc "propertyName" discriminator -> (
              match List.assoc_opt "mapping" discriminator with
              | Some (`Assoc mapping) ->
                  List.filter_map
                    (fun (value, target) ->
                      let at =
                        pointer ^ "/discriminator/mapping/"
                        ^ Decode.escape value
                      in
                      match target with
                      | `String target
                        when String.starts_with ~prefix:Decode.base target
                             && Option.is_some
                                  (Decode.names ids
                                     { Decode.target; file; pointer = at }) ->
                          None
                      | target ->
                          Some
                            (refusal file at
                               (Printf.sprintf
                                  "maps %s to %s, which is no JSON Schema's $id"
                                  value
                                  (Yojson.Safe.to_string target))))
                    mapping
              | _ -> [])
          | _ -> [])
        @ List.concat_map
            (fun (key, value) -> walk (pointer ^ "/" ^ Decode.escape key) value)
            members
    | `List items ->
        List.concat
          (List.mapi
             (fun i item -> walk (pointer ^ "/" ^ string_of_int i) item)
             items)
    | _ -> []
  in
  walk "" json

(* Where an integer, in [file], states no maximum or no minimum, or one past
   the largest integer every SDK's numbers hold exactly (2^53 - 1) or below
   the least (-(2^53 - 1)): Protocol bounds every integer on both sides, so
   every SDK refuses the same values, and no decoder's own bound decides. The
   integers of a schema a model is held to are [unbounded]'s. *)
let largest_integer = 9007199254740991
let least_integer = -largest_integer

let bounded file (json : Yojson.Safe.t) =
  let integer = function
    | Some (`String "integer") -> true
    | Some (`List kinds) -> List.mem (`String "integer") kinds
    | _ -> false
  in
  let rec walk pointer (json : Yojson.Safe.t) =
    match json with
    | `Assoc members ->
        (if integer (List.assoc_opt "type" members) then
           match
             ( List.assoc_opt "maximum" members,
               List.assoc_opt "exclusiveMaximum" members )
           with
           | Some (`Int maximum), None when maximum <= largest_integer -> []
           | None, Some (`Int maximum) when maximum <= largest_integer + 1 -> []
           | None, None ->
               [
                 refusal file pointer
                   (Printf.sprintf
                      "is an integer with no maximum: every integer states \
                       one, %d at the most"
                      largest_integer);
               ]
           | _ ->
               [
                 refusal file pointer
                   (Printf.sprintf
                      "is an integer whose maximum is past %d, the largest \
                       every SDK's numbers hold exactly"
                      largest_integer);
               ]
         else [])
        @ (if integer (List.assoc_opt "type" members) then
             match
               ( List.assoc_opt "minimum" members,
                 List.assoc_opt "exclusiveMinimum" members )
             with
             | Some (`Int minimum), None when minimum >= least_integer -> []
             | None, Some (`Int minimum) when minimum >= least_integer - 1 -> []
             | None, None ->
                 [
                   refusal file pointer
                     (Printf.sprintf
                        "is an integer with no minimum: every integer states \
                         one, %d at the least"
                        least_integer);
                 ]
             | _ ->
                 [
                   refusal file pointer
                     (Printf.sprintf
                        "is an integer whose minimum is below %d, the least \
                         every SDK's numbers hold exactly"
                        least_integer);
                 ]
           else [])
        @ List.concat_map
            (fun (key, value) -> walk (pointer ^ "/" ^ Decode.escape key) value)
            members
    | `List items ->
        List.concat
          (List.mapi
             (fun i item -> walk (pointer ^ "/" ^ string_of_int i) item)
             items)
    | _ -> []
  in
  walk "" json

(* Where a number of a schema a model is held to, in [file], states a bound.
   It is sent to a provider to hold a model's reply to, and not every provider
   takes a schema that bounds a number: what reads the reply holds the number
   to its bounds. *)
let unbounded file (json : Yojson.Safe.t) =
  let rec walk pointer (json : Yojson.Safe.t) =
    match json with
    | `Assoc members ->
        List.concat_map
          (fun (key, (value : Yojson.Safe.t)) ->
            match (key, value) with
            | ( ("minimum" | "maximum" | "exclusiveMinimum" | "exclusiveMaximum"),
                (`Int _ | `Intlit _ | `Float _) ) ->
                [
                  refusal file pointer
                    (Printf.sprintf
                       "states %s, and a schema a model is held to bounds no \
                        number: not every provider takes one that does"
                       key);
                ]
            | _ -> walk (pointer ^ "/" ^ Decode.escape key) value)
          members
    | `List items ->
        List.concat
          (List.mapi
             (fun i item -> walk (pointer ^ "/" ^ string_of_int i) item)
             items)
    | _ -> []
  in
  walk "" json

let bounds file =
  if Places.holds_a_model file then unbounded file else bounded file

(* Each JSON file of specs/src the model holds, as a path from it, and the
   value the file holds. [Repository.canonical] spells a value as its file's
   text. *)
let files (spec : t) =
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

(* Each JSON file of specs/src, as the printer spells [spec]'s value there and
   a reader reads it again: a number is an integer or not as the file writes
   it. Or each value [Repository.canonical] cannot spell. *)
let printed spec =
  Result.map
    (List.map (fun (file, text) -> (file, Yojson.Safe.from_string text)))
    (Repository.spelled (files spec))

(* The JSON Schema at [place] in [spec]: none where no schema it holds is
   there. *)
let schema_at (spec : t) ({ file; pointer } : Validate.place) =
  Option.bind (List.assoc_opt file spec.schemas) (Schema.at_pointer pointer)

(* The model of what it is given, and what that holds: each schema's [$id],
   the services' schemas, the tables' files and errors/codes.json's codes. Or
   the [$id]s two schemas state. *)
let assemble ~gateway ~archivist ~path_items ~parameters ~responses ~schemas
    tables =
  let+ ids =
    Decode.ids
      (List.filter_map
         (fun (file, (schema : Schema.t)) ->
           match schema with
           | Schema { id = Some id; _ } -> Some (id, file)
           | _ -> None)
         schemas)
  in
  let printed = Tables.encode tables in
  let table_files = List.sort compare (List.map fst printed) in
  {
    gateway;
    archivist;
    path_items;
    parameters;
    responses;
    schemas;
    services = Places.service_schemas ~tables:table_files (List.map fst schemas);
    tables;
    table_files;
    codes =
      Codes_rules.codes ~read_json:(fun file -> List.assoc_opt file printed);
    ids;
  }

(* Spec, lowered from what Author places: each file the value a reader reads
   there, each kind in its files' order. The rules are not run here. *)
let lower ~gateway ~archivist ~path_items ~parameters ~responses ~schemas tables
    =
  let lowered placed =
    List.sort (fun (a, _) (b, _) -> compare a b) (List.map Author.lower placed)
  in
  assemble
    ~gateway:(snd (Author.lower gateway))
    ~archivist:(snd (Author.lower archivist))
    ~path_items:(lowered path_items) ~parameters:(lowered parameters)
    ~responses:(lowered responses) ~schemas:(lowered schemas) tables

let extraction_cases = "smelter/extraction-cases.json"

(* Each fixture smelter/extraction-cases.json names, by its place in the
   table, as a path from the repository's root: in the directory "fixtures"
   names, each case's, and each of "heldBeside", which no case names. *)
let fixtures_of (extraction : Tables.Smelter_extraction_cases.t) =
  let cased =
    List.concat
      (List.mapi
         (fun i (case : Tables.Smelter_extraction_cases.cases_item) ->
           match case with
           | Read { fixture; _ } | File_declined { fixture; _ } ->
               [ (Printf.sprintf "/cases/%d/fixture" i, fixture) ]
           | Bytes_declined _ -> [])
         extraction.cases)
  in
  let ({ encrypted; legible_scan }
        : Tables.Smelter_extraction_cases.held_beside) =
    extraction.held_beside
  in
  let beside =
    [
      ("/heldBeside/encrypted", encrypted);
      ("/heldBeside/legibleScan", legible_scan);
    ]
  in
  match
    List.filter
      (fun (_, name) -> List.exists (fun (_, cased) -> cased = name) cased)
      beside
  with
  | [] ->
      Ok
        (List.map
           (fun (pointer, name) ->
             (pointer, Filename.concat extraction.fixtures name))
           (cased @ beside))
  | also_cased ->
      Error
        (List.map
           (fun (pointer, name) ->
             refusal extraction_cases pointer
               (Printf.sprintf
                  "names the fixture %s, which a case names, and no case names \
                   a fixture held beside the table"
                  name))
           also_cased)

let stem file = Filename.remove_extension (Filename.basename file)

(* Each directory [file] is in, from its own up to specs/src's top. *)
let rec parents file =
  match Filename.dirname file with
  | "." -> []
  | parent -> parent :: parents parent

(* D5: each of [directories] not named in kebab case. *)
let misnamed_directories directories =
  List.sort_uniq compare directories
  |> List.filter_map (fun directory ->
      let name = Filename.basename directory in
      if Places.is_kebab name then None
      else
        Some
          (refusal directory ""
             (Printf.sprintf
                "is a directory named %s, and a directory's name is in kebab \
                 case"
                name)))

(* What of the directory of the fixtures at [root], the repository's root,
   is not as smelter/extraction-cases.json names it: a directory the table
   names other than "fixtures" beside the table's module ([modules], each
   printed file's module, from the root); a fixture it names that Protocol
   does not have; and in the directory, a file it does not name, a file not
   named in kebab case, and a directory. *)
let fixtures ~root ~modules (spec : t) =
  let extraction = spec.tables.smelter_extraction_cases in
  let beside_module =
    Filename.concat
      (Filename.dirname
         (List.assoc
            (Filename.concat Repository.specs extraction_cases)
            modules))
      "fixtures"
  in
  if extraction.fixtures <> beside_module then
    [
      refusal extraction_cases "/fixtures"
        (Printf.sprintf
           "names %s, and the fixtures are kept beside the table's module, in \
            %s"
           extraction.fixtures beside_module);
    ]
  else
    match fixtures_of extraction with
    | Error errors -> errors
    | Ok named ->
        let directory = Filename.concat root extraction.fixtures in
        let kept =
          if Sys.file_exists directory then
            Sys.readdir directory |> Array.to_list |> List.sort compare
            |> List.map (Filename.concat extraction.fixtures)
          else []
        in
        let missing =
          List.filter_map
            (fun (pointer, fixture) ->
              if List.mem fixture kept then None
              else
                Some
                  (refusal extraction_cases pointer
                     (Printf.sprintf
                        "names the fixture %s, which Protocol does not have"
                        fixture)))
            named
        in
        let held =
          List.concat_map
            (fun file ->
              if Sys.is_directory (Filename.concat root file) then
                [
                  refusal file ""
                    "is a directory, and the directory of the fixtures holds \
                     files alone";
                ]
              else
                (if List.exists (fun (_, fixture) -> fixture = file) named then
                   []
                 else [ refusal file "" "a file the model does not know" ])
                @
                if Places.is_kebab (stem file) then []
                else
                  [
                    refusal file ""
                      (Printf.sprintf
                         "is named %s, and a fixture is named in kebab case"
                         (stem file));
                  ])
            kept
        in
        missing @ held

(* The areas [files] are in, paths from specs/src ([Places.is_area]). *)
let areas files =
  List.sort_uniq compare
    (List.filter_map
       (fun file ->
         match String.split_on_char '/' file with
         | area :: _ :: _ when Places.is_area area -> Some area
         | _ -> None)
       files)

(* No refusal, or what [spec] says that Protocol does not, read as its files
   hold it: [references], each reference it holds written where it is, and
   [checked], what [Author.checking] refuses of each JSON Schema and each
   reference it holds. A refusal is given only once what it rests on holds:
   a value each file can spell, and what each value's type admits and
   Protocol does not ([checked], and each OpenAPI value's); then a reference
   that names what its place calls for, and an [$id] and a [$schema] where
   only a schema's file states them, at its root; then every other rule. *)
let held_refusals (spec : t) ~references ~checked ~schemas =
  let* texts = Repository.spelled (files spec) in
  let files = List.map fst texts in
  let documents = [ spec.gateway; spec.archivist ] in
  (* What a document, and a path item it names, names: the files a reader
     reads as path items, parameters and responses. *)
  let named values references =
    let named = named_files spec.ids files references in
    List.filter (fun (file, _) -> List.mem file named) values
  in
  let path_references =
    List.concat_map
      (fun (document : Openapi.document) -> List.map snd document.paths)
      documents
  in
  let path_items = named spec.path_items path_references in
  let parameter_references =
    List.concat_map component_parameters documents
    @ List.concat_map (fun (_, item) -> operation_parameters item) path_items
  in
  let parameters = named spec.parameters parameter_references in
  let response_references =
    List.concat_map component_responses documents
    @ List.concat_map (fun (_, item) -> operation_responses item) path_items
  in
  let responses = named spec.responses response_references in
  let unread =
    let unread what values named =
      List.filter_map
        (fun (file, _) ->
          if List.mem_assoc file named then None
          else
            Some (refusal file "" (Printf.sprintf "is %s nothing names" what)))
        values
    in
    unread "a path item" spec.path_items path_items
    @ unread "a parameter" spec.parameters parameters
    @ unread "a response" spec.responses responses
  in
  let json = Hashtbl.create 1024 in
  List.iter
    (fun (file, text) ->
      Hashtbl.replace json file (Yojson.Safe.from_string text))
    texts;
  let decoded = Hashtbl.create 1024 in
  let read kind file =
    Hashtbl.replace decoded file (kind, Hashtbl.find json file)
  in
  read Document "openapi.json";
  read Document "archivist/openapi.json";
  List.iter (fun (file, _) -> read Path_item file) path_items;
  List.iter (fun (file, _) -> read Parameter file) parameters;
  List.iter (fun (file, _) -> read Response file) responses;
  List.iter (read Table) spec.table_files;
  List.iter (fun (file, _) -> read Schema_file file) spec.schemas;
  let references =
    List.filter
      (fun (reference : Decode.reference) -> Hashtbl.mem decoded reference.file)
      references
  in
  let at file =
    List.map (fun (pointer, message) -> refusal file pointer message)
  in
  let admitted =
    List.filter
      (fun (error : Decode.error) -> Hashtbl.mem decoded error.file)
      checked
    @ at "openapi.json" (Openapi.document_refusals spec.gateway)
    @ at "archivist/openapi.json" (Openapi.document_refusals spec.archivist)
    @ List.concat_map
        (fun (file, item) -> at file (Openapi.path_item_refusals item))
        path_items
    @ List.concat_map
        (fun (file, parameter) ->
          at file (Openapi.parameter_refusals parameter))
        parameters
  in
  let* () = unrefused admitted in
  let ids = spec.ids in
  (* A schema is named by its [$id], and by nothing else; a path item or a
     response by its path. *)
  let by_path (reference : Decode.reference) =
    not
      (String.starts_with ~prefix:Decode.base reference.target
      || String.starts_with ~prefix:"#" reference.target)
  in
  let unnamed (reference : Decode.reference) =
    refused_at reference
      (Printf.sprintf "names %s, an $id no JSON Schema states" reference.target)
  in
  let by_its_id (reference : Decode.reference) target =
    refused_at reference
      (Printf.sprintf
         "names the JSON Schema %s by its path: a JSON Schema is named by its \
          $id, %s"
         reference.target
         (Decode.base ^ Filename.basename target))
  in
  let whole kind (reference : Decode.reference) =
    match Decode.names ids reference with
    | None -> Some (unnamed reference)
    | Some (target, fragment) -> (
        match Hashtbl.find_opt decoded target with
        | Some (Schema_file, _) when by_path reference ->
            Some (by_its_id reference target)
        | Some (found, _) when found = kind && fragment = "" -> None
        | Some (found, _) ->
            Some
              (refused_at reference
                 (Printf.sprintf "names %s, %s where %s belongs"
                    reference.target (kind_name found) (kind_name kind)))
        | None ->
            Some
              (refused_at reference
                 (Printf.sprintf "names %s, which Protocol does not have"
                    reference.target)))
  in
  let schema (reference : Decode.reference) =
    match Decode.names ids reference with
    | None -> Some (unnamed reference)
    | Some (target, fragment) -> (
        match Hashtbl.find_opt decoded target with
        | Some (Schema_file, _) when by_path reference ->
            Some (by_its_id reference target)
        | Some (Schema_file, _) when fragment = "" -> None
        | Some ((Schema_file as found), json) -> (
            match Decode.at_pointer fragment json with
            | None ->
                Some
                  (refused_at reference
                     (Printf.sprintf "names %s, which is nothing in %s"
                        reference.target (kind_name found)))
            | Some _ when Hashtbl.mem schemas (target, fragment) -> None
            | Some _ ->
                Some
                  (refused_at reference
                     (Printf.sprintf "names %s, which is not a JSON Schema"
                        reference.target)))
        | Some (found, _) ->
            Some
              (refused_at reference
                 (Printf.sprintf "names %s, %s where a JSON Schema belongs"
                    reference.target (kind_name found)))
        | None ->
            Some
              (refused_at reference
                 (Printf.sprintf "names %s, which Protocol does not have"
                    reference.target)))
  in
  let schema_file_references =
    List.concat_map
      (fun (document : Openapi.document) ->
        List.map snd document.components.schemas)
      documents
  in
  let placed =
    path_references @ parameter_references @ response_references
    @ schema_file_references
  in
  let unresolved =
    List.filter_map (whole Path_item) path_references
    @ List.filter_map (whole Parameter) parameter_references
    @ List.filter_map (whole Response) response_references
    @ List.filter_map (whole Schema_file) schema_file_references
    @ List.filter_map schema
        (List.filter
           (fun reference -> not (List.exists (same reference) placed))
           references)
  in
  let stated =
    Hashtbl.fold
      (fun file (kind, json) found ->
        identity kind file json @ mappings ids file json @ bounds file json
        @ found)
      decoded []
    |> List.sort compare
  in
  let* () = unrefused (unread @ unresolved @ stated) in
  let tables_here = spec.table_files in
  let areas = areas files in
  let gateway = spec.gateway and archivist = spec.archivist in
  let tables = spec.tables and codes = spec.codes in
  (* D1's generic check: every table has its schema, every schema that is
     a table's has its table, and each table is what its schema says. *)
  let read_json file = Option.map snd (Hashtbl.find_opt decoded file) in
  let schema_at ({ file; pointer } : Validate.place) =
    Hashtbl.find_opt schemas (file, pointer)
  in
  let names_case_table file (node : Yojson.Safe.t option) =
    match node with
    | Some (`Assoc [ ("$ref", `String target) ]) ->
        fst (Decode.resolve ids { target; file; pointer = "" })
        = Places.case_table
    | _ -> false
  in
  let orphan_schemas =
    List.filter_map
      (fun file ->
        match String.split_on_char '/' file with
        | [ area; name ]
          when List.mem area areas
               && Filename.check_suffix name ".json"
               && name.[0] >= 'A'
               && name.[0] <= 'Z'
               && not
                    (List.exists
                       (fun table -> Places.schema_of table = file)
                       tables_here) -> (
            match read_json file with
            | Some json ->
                let top =
                  (match Decode.at_pointer "/allOf" json with
                    | Some (`List parts) -> List.map Option.some parts
                    | _ -> [])
                  @ [ Decode.at_pointer "/properties/$comment" json ]
                in
                if List.exists (names_case_table file) top then
                  Some
                    (refusal file ""
                       "is a table's schema, and no table beside it is named \
                        for it")
                else None
            | None -> None)
        | _ -> None)
      files
  in
  let validation =
    List.concat_map
      (fun table ->
        let schema_file = Places.schema_of table in
        match
          (read_json table, schema_at { file = schema_file; pointer = "" })
        with
        | _, None ->
            [
              refusal table ""
                (Printf.sprintf "has no schema, which would be %s" schema_file);
            ]
        | None, _ -> []
        | Some json, Some schema ->
            List.map
              (fun (pointer, message) -> refusal table pointer message)
              (Validate.errors ids ~codes schema_at schema json ""))
      tables_here
  in
  (* D9: the gateway's document is the public API. It lists every component
     schema and discovery's, and nothing else; a component refers to
     components alone, and so does a gateway route; a discovery schema refers
     to discovery's schemas and the kinds of id alone; and a component only
     Archivist's document reaches is Archivist's own. *)
  let target reference = fst (Decode.resolve ids reference) in
  let is_schema file =
    match Hashtbl.find_opt decoded file with
    | Some (Schema_file, _) -> true
    | _ -> false
  in
  let written_in = Hashtbl.create 1024 in
  List.iter
    (fun (reference : Decode.reference) ->
      Hashtbl.add written_in reference.file reference)
    references;
  let refers file = Hashtbl.find_all written_in file in
  let reach roots =
    let seen = Hashtbl.create 256 in
    let rec visit file =
      if not (Hashtbl.mem seen file) then (
        Hashtbl.replace seen file ();
        List.iter (fun reference -> visit (target reference)) (refers file))
    in
    List.iter visit roots;
    seen
  in
  let routes (document : Openapi.document) =
    let items =
      List.map (fun (_, reference) -> target reference) document.paths
    in
    items
    @ List.map target
        (component_parameters document
        @ component_responses document
        @ List.concat_map
            (fun file ->
              match List.assoc_opt file path_items with
              | Some item ->
                  operation_parameters item @ operation_responses item
              | None -> [])
            items)
  in
  let gateway_routes = routes gateway in
  let listed =
    List.map (fun (_, reference) -> target reference) gateway.components.schemas
  in
  let unlisted =
    List.filter_map
      (fun file ->
        if
          Places.is_component file
          && Filename.check_suffix file ".json"
          && not (List.mem file listed)
        then
          Some
            (refusal file ""
               "is a component schema, and the gateway's document does not \
                list it")
        else None)
      files
  in
  let listed_elsewhere =
    List.filter_map
      (fun (_, (reference : Decode.reference)) ->
        let file = target reference in
        if
          Places.is_component file
          || String.starts_with ~prefix:Places.discovery file
        then None
        else
          Some
            (refused_at reference
               (Printf.sprintf
                  "lists %s, %s, which is neither a component schema nor \
                   discovery's: the gateway's document lists the public \
                   schemas alone"
                  reference.target file)))
      gateway.components.schemas
  in
  let leaves_components =
    List.filter_map
      (fun (reference : Decode.reference) ->
        if
          Places.is_component reference.file
          && not (Places.is_component (target reference))
        then
          Some
            (refused_at reference
               (Printf.sprintf
                  "names %s, %s, outside components/schemas: a component \
                   schema refers to component schemas alone"
                  reference.target (target reference)))
        else None)
      references
  in
  let route_leaves =
    List.concat_map
      (fun file ->
        List.filter_map
          (fun (reference : Decode.reference) ->
            let named = target reference in
            if is_schema named && not (Places.is_component named) then
              Some
                (refused_at reference
                   (Printf.sprintf
                      "names %s, %s, outside components/schemas: what a \
                       gateway route uses is a component schema"
                      reference.target named))
            else None)
          (List.rev (refers file)))
      (List.sort_uniq compare gateway_routes)
  in
  (* A parameter the gateway's document lists is one each of its operations
     takes, as the trace context's headers are: a client sends them on any
     request, and the gateway reads them from any. *)
  let untaken =
    let shared = List.map target (component_parameters gateway) in
    List.concat_map
      (fun (_, reference) ->
        let file = target reference in
        match List.assoc_opt file path_items with
        | None -> []
        | Some item ->
            List.concat_map
              (fun (operation : Openapi.operation) ->
                let taken =
                  List.map target
                    (List.filter_map
                       (function
                         | Openapi.Ref reference -> Some reference
                         | Openapi.Inline _ -> None)
                       (Option.value operation.parameters ~default:[]))
                in
                List.filter_map
                  (fun parameter ->
                    if List.mem parameter taken then None
                    else
                      Some
                        (refusal file ""
                           (Printf.sprintf
                              "%s does not take %s, which the gateway's \
                               document lists, and each of its operations \
                               takes"
                              operation.operation_id parameter)))
                  shared)
              (operations item))
      gateway.paths
  in
  let bus =
    List.concat_map
      (fun (channel : Tables.Bus_registry.channels_item) ->
        match channel with
        | Schema { schema; validate; _ } | Envelope { schema; validate; _ } ->
            schema :: Option.to_list validate
        | Stored_event { payload; validate; _ } ->
            payload :: Option.to_list validate
        | Void { validate; _ } | Empty { validate; _ } ->
            Option.to_list validate)
      tables.bus_registry.channels
    |> List.map (fun name -> Places.components ^ name ^ ".json")
  in
  let public = reach (gateway_routes @ bus) in
  let archivists =
    reach
      (routes archivist
      @ List.map
          (fun (_, reference) -> target reference)
          archivist.components.schemas)
  in
  let kinds_of_id =
    List.map
      (fun (kind : Tables.Identifiers_kinds.kinds_item) ->
        Places.components ^ kind.schema ^ ".json")
      tables.identifiers_kinds.kinds
  in
  (* A kind of id is nobody's own: links name things by it too. *)
  let archivists_alone =
    Hashtbl.fold
      (fun file () found ->
        if
          Places.is_component file
          && (not (Hashtbl.mem public file))
          && not (List.mem file kinds_of_id)
        then
          refusal file ""
            "is reached by Archivist's document alone, not by a gateway route \
             or the bus: it is Archivist's own, so its place is archivist/"
          :: found
        else found)
      archivists []
    |> List.sort compare
  in
  let public_api =
    unlisted @ listed_elsewhere @ leaves_components @ route_leaves
    @ archivists_alone
  in
  let leaves_discovery =
    let in_discovery = String.starts_with ~prefix:Places.discovery in
    List.filter_map
      (fun (reference : Decode.reference) ->
        let target = target reference in
        if
          in_discovery reference.file
          && (not (in_discovery target))
          && not (List.mem target kinds_of_id)
        then
          Some
            (refused_at reference
               (Printf.sprintf
                  "names %s, %s, outside discovery/: a discovery schema refers \
                   to discovery's schemas and the kinds of id alone"
                  reference.target target))
        else None)
      references
  in
  let client_surface =
    Client_surface.refusals ~ids ~read_json ~schema_at
      ~registry:tables.bus_registry tables.client_surface
  in
  let mcp_rules =
    Mcp_rules.refusals ~read_json ~registry:tables.bus_registry
      ~surface:tables.client_surface tables.mcp_tools
  in
  let reply_bounds =
    Reply_bounds.refusals ~ids ~schema_at tables.bus_registry
      tables.bus_reply_bounds
  in
  let offset_units =
    Offset_units.refusals ~tables:tables_here ~areas
      ~text:(fun file -> List.assoc_opt file texts)
      ~read_json files
  in
  let registry_rules =
    Registry_rules.refusals ~read_json
      ~roles:
        (List.map
           (fun (r : Tables.Principals_roles.roles_item) -> r.role)
           tables.principals_roles.roles)
      tables.bus_registry
  in
  let followed_rules =
    Followed_rules.refusals ~ids ~schema_at ~read_json tables.bus_registry
      tables.weaver_fold_cases
  in
  let stream_rules =
    Stream_rules.refusals ~read_json tables.bus_registry
      tables.identifiers_link_cases tables.follower_follow_cases
  in
  let jobs_rules = Jobs_rules.refusals ~ids ~read_json in
  let archivist_rules = Archivist_rules.refusals ~ids ~read_json in
  let smelter_rules = Smelter_rules.refusals ~read_json in
  let telemetry_rules = Telemetry_rules.refusals ~read_json in
  let logged_rules = Logged_rules.refusals ~read_json in
  let boot_rules = Boot_rules.refusals ~read_json in
  let worker_rules = Worker_rules.refusals ~read_json in
  let librarian_rules = Librarian_rules.refusals ~ids ~read_json in
  let inference_rules = Inference_rules.refusals ~read_json in
  let graph_rules = Graph_rules.refusals ~read_json in
  let identifiers_rules =
    Identifiers_rules.refusals ~ids ~read_json files tables.identifiers_kinds
  in
  let client_types_rules = Client_types_rules.refusals ~ids ~files ~read_json in
  let protocol_rules = Protocol_rules.refusals ~ids ~read_json in
  let control_rules =
    Control_rules.refusals ~ids ~read_json
      ~service_groups:tables.control_service_groups tables.control_methods
  in
  let retry_rules =
    Retry_rules.refusals ~read_json tables.retry_rules tables.retry_cases
  in
  let binary_rules = Binary_rules.refusals tables.json_binary_cases in
  let media_types_rules =
    Media_types_rules.refusals tables.media_types_registry
  in
  let svg_size_rules =
    Svg_size_rules.refusals tables.annotations_svg_size_cases
  in
  let shape_rules = Shape_rules.refusals ~ids ~files ~schema_at ~read_json in
  let option_defaults = Option_defaults.refusals ~ids ~read_json ~schema_at in
  let timing_rules = Timing_rules.refusals ~read_json in
  let fragments =
    Media_fragment_rules.refusals tables.annotations_media_fragment_cases
  in
  let codes_rules =
    Codes_rules.refusals ~read_json
      ~schema_files:
        (List.filter
           (fun file ->
             match Hashtbl.find_opt decoded file with
             | Some (Schema_file, _) -> true
             | _ -> false)
           files)
  in
  let path_item_names =
    List.filter_map
      (fun (file, item) ->
        let stated = Filename.remove_extension (Filename.basename file) in
        match path_item_name item with
        | Some name when name = stated -> None
        | Some name ->
            Some
              (refusal file ""
                 (Printf.sprintf
                    "is named %s, and a path item's file is named by its \
                     operationId, %s"
                    stated name))
        | None ->
            Some
              (refusal file ""
                 "holds operations whose operationIds share no name after \
                  their verbs, and a path item's file is named by the name \
                  they share"))
      path_items
  in
  (* D5: a file that names a component, a schema, a parameter or a response,
     is the component's name in PascalCase. A document lists each component by that
     name, and no two responses share one. *)
  let pascal name =
    name <> ""
    && name.[0] >= 'A'
    && name.[0] <= 'Z'
    && String.for_all
         (fun c ->
           (c >= 'A' && c <= 'Z')
           || (c >= 'a' && c <= 'z')
           || (c >= '0' && c <= '9'))
         name
  in
  let component_files =
    Hashtbl.fold
      (fun file (kind, _) found ->
        match kind with
        | (Schema_file | Parameter | Response) when not (pascal (stem file)) ->
            refusal file ""
              (Printf.sprintf
                 "is named %s, and %s's file is its name in PascalCase"
                 (stem file) (kind_name kind))
            :: found
        | _ -> found)
      decoded []
    |> List.sort compare
  in
  (* D5: every directory the model places a file in is named in kebab case. *)
  let directory_names =
    misnamed_directories
      (Hashtbl.fold (fun file _ found -> parents file @ found) decoded [])
  in
  let listed_names =
    List.concat_map
      (fun (document : Openapi.document) ->
        List.filter_map
          (fun (name, reference) ->
            let file = target reference in
            if name = stem file then None
            else
              Some
                (refused_at reference
                   (Printf.sprintf
                      "lists %s as %s, and a document lists a component by its \
                       file's name, %s"
                      file name (stem file))))
          (document.components.schemas
          @ Option.value document.components.parameters ~default:[]
          @ Option.value document.components.responses ~default:[]))
      documents
  in
  let shared_responses =
    let files = List.map fst responses in
    List.filter_map
      (fun file ->
        match
          List.filter
            (fun other -> other <> file && stem other = stem file)
            files
        with
        | [] -> None
        | others ->
            Some
              (refusal file ""
                 (Printf.sprintf
                    "is the response %s, as %s is: a response is named by its \
                     file, and no two share a name"
                    (stem file)
                    (String.concat ", " others))))
      files
  in
  let services = spec.services in
  let empty_services =
    List.filter_map
      (fun area ->
        if
          List.exists
            (fun file -> String.starts_with ~prefix:(area ^ "/") file)
            services
        then None
        else
          Some
            (refusal area ""
               "is a service's area (Places.services) and holds no schema of \
                the service's"))
      Places.services
  in
  unrefused
    (orphan_schemas @ untaken @ path_item_names @ component_files @ fragments
   @ directory_names @ listed_names @ shared_responses @ empty_services
   @ validation @ public_api @ leaves_discovery @ client_surface @ mcp_rules
   @ reply_bounds @ offset_units @ registry_rules @ followed_rules
   @ stream_rules @ jobs_rules @ archivist_rules @ smelter_rules
   @ identifiers_rules @ client_types_rules @ protocol_rules @ control_rules
   @ retry_rules @ binary_rules @ worker_rules @ librarian_rules @ graph_rules
   @ shape_rules @ codes_rules @ telemetry_rules @ logged_rules @ boot_rules
   @ inference_rules @ option_defaults @ timing_rules @ media_types_rules
   @ svg_size_rules)

(* [spec], each file walked as it holds it ([Author.visit]). *)
let stamp visit (spec : t) =
  let each stamp =
    List.map (fun (file, value) -> (file, stamp visit file "" value))
  in
  let gateway = Author.stamp_document visit "openapi.json" "" spec.gateway in
  let archivist =
    Author.stamp_document visit "archivist/openapi.json" "" spec.archivist
  in
  let path_items = each Author.stamp_path_item spec.path_items in
  let parameters = each Author.stamp_parameter spec.parameters in
  let responses = each Author.stamp_response spec.responses in
  let schemas = each Author.stamp_schema spec.schemas in
  let tables = Tables.stamp visit spec.tables in
  let given file =
    List.iter (fun (pointer, schema) -> visit.schema file pointer schema)
  in
  given Client_surface.file (Client_surface.schemas tables.client_surface);
  given Option_defaults.file
    (Option_defaults.schemas tables.client_option_defaults);
  {
    spec with
    gateway;
    archivist;
    path_items;
    parameters;
    responses;
    schemas;
    tables;
  }

(* What the model says that Protocol does not ([held_refusals]), read as its
   files hold it: each reference written where it is, naming what it names,
   and what it holds derived again ([assemble]). *)
let refusals (spec : t) =
  let references = ref [] and checked = ref [] in
  let schemas = Hashtbl.create 65536 in
  let checking = Author.checking (fun error -> checked := error :: !checked) in
  let visit =
    {
      Author.reference =
        (fun file pointer (reference : Decode.reference) ->
          let written =
            checking.reference file pointer { reference with file; pointer }
          in
          references := written :: !references;
          written);
      schema =
        (fun file pointer schema ->
          Hashtbl.replace schemas (file, pointer) schema;
          checking.schema file pointer schema);
    }
  in
  let walked = stamp visit spec in
  Result.fold
    ~ok:(fun () -> [])
    ~error:Fun.id
    (let* spec =
       assemble ~gateway:walked.gateway ~archivist:walked.archivist
         ~path_items:walked.path_items ~parameters:walked.parameters
         ~responses:walked.responses ~schemas:walked.schemas walked.tables
     in
     held_refusals spec ~references:(List.rev !references)
       ~checked:(List.rev !checked) ~schemas)
