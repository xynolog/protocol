(* The Archivist is specified: what it keeps and how it is started is stated
   for a second implementation to read instead of the code.

   - Each file the record keeps has a schema, Archivist's own (archivist/) or
     a component, and so does each part of its configuration.
   - ArchivistConfig defaults nothing, and leaves optional only a job's or an
     actor's engine, which is absent when it has none.
   - The engines' job types are exactly JobType, their mark motivations
     exactly Motivation, and what their yield engines yield is what a model
     makes: all JobYield names but an anchored text, which is read.
   - Each refusal of archivist/messages.json is of operations the registry
     says the Archivist answers, and each route's error is of an operation
     of the Archivist's API. Its refusal of an entity type not registered
     is the dispatcher's, word for word (dispatcher/messages.json).
   - contract/ARCHIVIST.md names each record schema, ArchivistConfig, each
     table of archivist/ by its module in definitions/, every persisted event
     of the bus and every route of Archivist's HTTP surface, as the model
     holds them. That one reads contract/, outside the model, so the
     repository's check holds it ([contract]), not [Spec.refusals]. *)

let record_schemas =
  [
    "ResourceView";
    "ResourceAnnotations";
    "EntityTypesProjection";
    "TagSchemasProjection";
    "ProfilesProjection";
    "StorageUriEntry";
  ]

let config_schemas = [ "ArchivistConfig"; "ArchivistEngines"; "Engine" ]
let protocol = "contract/ARCHIVIST.md"

(* What a yield job yields with no model: it is read from the resource. *)
let read_not_made = "anchored-text"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

let resolve ids file target =
  fst (Decode.resolve ids { target; file; pointer = "" })

let at pointer json = Decode.at_pointer pointer json
let text = function Some (`String s) -> Some s | _ -> None

let texts = function
  | Some (`List items) ->
      List.filter_map (function `String s -> Some s | _ -> None) items
  | _ -> []

let keys = function Some (`Assoc members) -> List.map fst members | _ -> []
let shown words = "[" ^ String.concat "," words ^ "]"

let refusals ~ids ~(read_json : string -> Yojson.Safe.t option) =
  let found = ref [] in
  let refuse file pointer fmt =
    Printf.ksprintf
      (fun message -> found := { Decode.file; pointer; message } :: !found)
      fmt
  in
  let file_of name =
    List.find_opt
      (fun file -> Option.is_some (read_json file))
      [ "archivist/" ^ name ^ ".json"; Places.components ^ name ^ ".json" ]
  in
  let schema name =
    Option.bind (file_of name) (fun file ->
        Option.map (fun json -> (file, json)) (read_json file))
  in
  List.iter
    (fun name ->
      if Option.is_none (file_of name) then
        refuse
          ("archivist/" ^ name ^ ".json")
          ""
          "%s has no schema in specs/src/archivist or \
           specs/src/components/schemas"
          name)
    (record_schemas @ config_schemas);
  let enum name =
    Option.fold ~none:[]
      ~some:(fun (_, json) -> texts (at "/enum" json))
      (schema name)
  in
  (match (schema "ArchivistConfig", schema "ArchivistEngines") with
  | Some (config_file, config), Some (engines_file, engines) ->
      let rec everything_stated file pointer path ~optional_allowed node =
        if Option.is_some (at "/default" node) then
          refuse file (pointer / "default") "ArchivistConfig defaults %s" path;
        if text (at "/type" node) = Some "object" then
          let required = texts (at "/required" node) in
          List.iter
            (fun name ->
              let property_at = if path = "" then name else path ^ "." ^ name in
              if (not (List.mem name required)) && not optional_allowed then
                refuse file
                  (pointer / "properties" / name)
                  "ArchivistConfig leaves %s optional" property_at;
              let property = Option.get (at ("" / "properties" / name) node) in
              let file, pointer, property =
                match text (at "/$ref" property) with
                | Some ref when resolve ids file ref = engines_file ->
                    (engines_file, "", engines)
                | _ -> (file, pointer / "properties" / name, property)
              in
              everything_stated file pointer property_at
                ~optional_allowed:
                  (List.mem property_at
                     [
                       "engines.jobs";
                       "engines.jobs.mark";
                       "engines.jobs.yield";
                       "engines.actors";
                     ])
                property)
            (keys (at "/properties" node))
      in
      everything_stated config_file "" "" ~optional_allowed:false config;
      let engine_job_types = keys (at "/properties/jobs/properties" engines) in
      let job_types = enum "JobType" in
      if List.sort compare engine_job_types <> List.sort compare job_types then
        refuse engines_file "/properties/jobs"
          "the engines' job types are %s, JobType is %s"
          (shown engine_job_types) (shown job_types);
      let engine_motivations =
        keys (at "/properties/jobs/properties/mark/properties" engines)
      in
      let motivations = enum "Motivation" in
      if List.sort compare engine_motivations <> List.sort compare motivations
      then
        refuse engines_file "/properties/jobs/properties/mark"
          "the engines' mark motivations are %s, Motivation is %s"
          (shown engine_motivations) (shown motivations);
      let engine_yields =
        keys (at "/properties/jobs/properties/yield/properties" engines)
      in
      let made = List.filter (( <> ) read_not_made) (enum "JobYield") in
      if List.sort compare engine_yields <> List.sort compare made then
        refuse engines_file "/properties/jobs/properties/yield"
          "the engines' yields are %s, and a model makes %s"
          (shown engine_yields) (shown made)
  | _ -> ());
  let messages = "archivist/messages.json" in
  let rows section =
    match Option.bind (read_json messages) (at section) with
    | Some (`List rows) -> rows
    | _ -> []
  in
  let answered_by_archivist =
    match Option.bind (read_json "bus/registry.json") (at "/operations") with
    | Some (`List operations) ->
        List.filter_map
          (fun op ->
            match text (at "/answeredBy" op) with
            | Some "archivist" -> text (at "/request" op)
            | _ -> None)
          operations
    | _ -> []
  in
  List.iteri
    (fun i row ->
      List.iteri
        (fun j op ->
          if not (List.mem op answered_by_archivist) then
            refuse messages
              ("/refusals" / string_of_int i / "operations" / string_of_int j)
              "%s is no operation the registry says the Archivist answers" op)
        (texts (at "/operations" row)))
    (rows "/refusals");
  let api = "archivist/openapi.json" in
  let operation_of route meth =
    Option.bind (read_json api) (fun openapi ->
        Option.bind
          (text (at ("/paths" / route / "$ref") openapi))
          (fun ref ->
            Option.bind
              (read_json (resolve ids api ref))
              (at ("" / String.lowercase_ascii meth))))
  in
  List.iteri
    (fun i row ->
      match (text (at "/method" row), text (at "/route" row)) with
      | Some meth, Some route when Option.is_none (operation_of route meth) ->
          refuse messages
            ("/http" / string_of_int i / "route")
            "%s %s is no operation of the Archivist's API" meth route
      | _ -> ())
    (rows "/http");
  let named_message file section name =
    Option.bind (read_json file) (fun table ->
        match at section table with
        | Some (`List rows) ->
            List.find_map
              (fun row ->
                if text (at "/name" row) = Some name then
                  text (at "/message" row)
                else None)
              rows
        | _ -> None)
  in
  (match
     ( named_message messages "/refusals" "entity-type-not-registered",
       named_message "dispatcher/messages.json" "/refusals"
         "entity-type-not-registered" )
   with
  | Some archivist, Some dispatcher when archivist <> dispatcher ->
      refuse messages "/refusals"
        "the Archivist refuses an entity type not registered in %S, and the \
         dispatcher in %S"
        archivist dispatcher
  | Some _, Some _ -> ()
  | _ ->
      refuse messages "/refusals"
        "the Archivist's and the dispatcher's refusals of an entity type not \
         registered are not both stated (entity-type-not-registered)");
  List.rev !found

(* contract/ARCHIVIST.md, under the repository's [root], names what the
   Archivist keeps and answers: each route of [archivist], its document, each
   table of [table_files] in archivist/ by the module [modules] says it is
   written of (Definitions.modules), and each persisted event of [registry],
   as the model holds them. *)
let contract ~root ~(archivist : Openapi.document) ~table_files ~modules
    (registry : Tables.Bus_registry.t) =
  let path = Filename.concat root protocol in
  let refuse message = { Decode.file = protocol; pointer = ""; message } in
  if not (Sys.file_exists path) then [ refuse "is missing" ]
  else
    let prose = In_channel.with_open_bin path In_channel.input_all in
    let contains term = Re.execp (Re.compile (Re.str term)) prose in
    let named what term =
      if contains term then []
      else [ refuse (Printf.sprintf "does not name %s %s" what term) ]
    in
    let persisted =
      List.filter_map
        (fun (c : Tables.Bus_registry.channels_item) ->
          match c with Stored_event { channel; _ } -> Some channel | _ -> None)
        registry.channels
    in
    let routes = List.map fst archivist.paths in
    List.concat_map (named "the schema") (record_schemas @ [ "ArchivistConfig" ])
    @ List.concat_map
        (fun table ->
          named "the table's module"
            (List.assoc (Filename.concat Repository.specs table) modules))
        (List.filter (String.starts_with ~prefix:"archivist/") table_files)
    @ (if persisted = [] then
         [
           refuse
             "is read against a bus registry that names no persisted event: \
              the check has lost what it reads";
         ]
       else [])
    @ List.concat_map
        (fun channel -> named "the persisted event" ("`" ^ channel ^ "`"))
        persisted
    @ List.concat_map
        (fun route -> named "the route" ("`" ^ route ^ "`"))
        routes
