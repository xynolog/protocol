(* Where Protocol's tables are, and where each one's schema is. A table is a
   JSON file at the top of an area of specs/src, named in kebab case, but an
   area's openapi.json, which is its API document; components/ and paths/
   are the gateway document's, and hold none. A case table is a table whose
   name ends "cases.json" (specs/README.md, "Case tables"). Both CaseTable.json
   and JsonSchema.json are at specs/src's top.

   A table's schema is beside it, named by the area and the file's stem in
   PascalCase, so jobs/retry-cases.json's is jobs/JobsRetryCases.json. That
   name is its model's too: the module Jobs_retry_cases. *)

let case_table = "CaseTable.json"

(* The gateway's public schemas (specs/README.md, "Layout"): its document
   lists every file of components/schemas and the client's discovery
   document's, which discovery/ holds. A service's own schemas are in its
   area. *)
let components = "components/schemas/"
let discovery = "discovery/"
let is_component file = String.starts_with ~prefix:components file

(* What a table member that holds a JSON Schema names: such a member is one,
   read as Schema reads any. *)
let json_schema = "JsonSchema.json"
let is_case_table table = String.ends_with ~suffix:"cases.json" table

let is_kebab name =
  name <> ""
  && (match name.[0] with 'a' .. 'z' -> true | _ -> false)
  && String.for_all
       (function 'a' .. 'z' | '0' .. '9' | '-' -> true | _ -> false)
       name

let stem name = Filename.remove_extension name

let is_table name =
  Filename.check_suffix name ".json"
  && name <> "openapi.json"
  && is_kebab (stem name)

let sorted_entries directory =
  Sys.readdir directory |> Array.to_list |> List.sort compare

(* The areas of specs/src at [root]: each directory at its top named in kebab
   case (D5), but components/ and paths/. Spec refuses a directory otherwise
   named. *)
let is_area name = name <> "components" && name <> "paths" && is_kebab name

let areas root =
  sorted_entries root
  |> List.filter (fun area ->
      is_area area && Sys.is_directory (Filename.concat root area))

(* Every table of specs/src at [root], as a path from it, in order. *)
let tables root =
  List.concat_map
    (fun area ->
      sorted_entries (Filename.concat root area)
      |> List.filter is_table
      |> List.map (fun name -> area ^ "/" ^ name))
    (areas root)

let area_and_stem table =
  match String.split_on_char '/' table with
  | [ area; name ] when is_kebab area && is_table name -> (area, stem name)
  | _ -> invalid_arg (table ^ " is not <area>/<stem>.json, where a table is")

let pascal words =
  String.split_on_char '-' words
  |> List.map String.capitalize_ascii
  |> String.concat ""

(* The schema of [table], from specs/src. *)
let schema_of table =
  let area, stem = area_and_stem table in
  area ^ "/" ^ pascal area ^ pascal stem ^ ".json"

(* The areas whose schemas are a service's own, such as its configuration
   document and its health answer (specs/README.md, "Layout"): each
   service's, and the stores' and the embedding model's. *)
let services =
  [
    "archivist";
    "dispatcher";
    "embedding";
    "gateway";
    "graph";
    "librarian";
    "smelter";
    "vectors";
    "weaver";
    "worker";
  ]

(* The services' schemas among [files], paths from specs/src, in order: each a
   JSON file at the top of a service's area, named in PascalCase, that is no
   schema of [tables]'. *)
let service_schemas ~tables files =
  let tables_schemas = List.map schema_of tables in
  List.concat_map
    (fun area ->
      List.filter
        (fun file ->
          Filename.dirname file = area
          && Filename.check_suffix file ".json"
          && (match (Filename.basename file).[0] with
            | 'A' .. 'Z' -> true
            | _ -> false)
          && not (List.mem file tables_schemas))
        files
      |> List.sort compare)
    services

(* The conformance corpus (conformance/sdk/README.md, "A case"): a directory
   of case files for each layer a suite puts a driver through, every JSON file
   in it one case, named by its file's stem. A case is what [corpus_case]
   says, and a line a driver writes what [driver_line] says; each schema, from
   specs/src, is read in the table dialect and has a model, named as its
   file's stem in snake case (Conformance_case), though neither is a
   table's. *)

(* The layer a directory's cases are of: what its runner reads. *)
type layer = Wire | Live | Worker

let corpus = [ Wire; Live; Worker ]

(* The directory of [layer]'s cases, as a path from the repository's root. *)
let layer_directory = function
  | Wire -> "conformance/sdk/wire"
  | Live -> "conformance/sdk/live"
  | Worker -> "conformance/worker/cases"

let corpus_case = "conformance/ConformanceCase.json"
let driver_line = "conformance/ConformanceDriverLine.json"
let corpus_models = [ corpus_case; driver_line ]

(* The implementations manifest (ConformanceImplementations.json): the file
   a run of the harness is given with --implementations. Its schema, from
   specs/src, is read in the table dialect and has a model, named as the
   corpus's are, though it is neither a table's nor the corpus's. *)
let implementations = "conformance/ConformanceImplementations.json"

(* Every model of the conformance harness's own files: the corpus's and the
   manifest's. *)
let harness_models = corpus_models @ [ implementations ]

(* The schemas a harness model reads in the table dialect through a [$ref]:
   its own, and the steps', fetches' and failures' the corpus's name. *)
let corpus_schemas =
  harness_models
  @ [
      "conformance/ConformanceStep.json";
      "conformance/ConformanceBusFetch.json";
      "conformance/ConformanceHttpFetch.json";
      "conformance/ConformanceFailure.json";
    ]

(* The name of the corpus model [file] holds, as a value: conformance_case. *)
let corpus_model_of file =
  let stem = stem (Filename.basename file) in
  let spelled = Buffer.create (String.length stem + 4) in
  String.iteri
    (fun i c ->
      if i > 0 && c >= 'A' && c <= 'Z' then Buffer.add_char spelled '_';
      Buffer.add_char spelled (Char.lowercase_ascii c))
    stem;
  Buffer.contents spelled

(* The name of [table]'s model, as a value: jobs_retry_cases. Its module is
   that name capitalized. *)
let model_of table =
  let area, stem = area_and_stem table in
  String.map (function '-' -> '_' | c -> c) (area ^ "_" ^ stem)

(* Where each thing Protocol is written is placed: its file, from specs/src,
   or from the repository's root for a corpus case, follows from its kind,
   its area and its name. *)
type document = Gateway | Archivist

type place =
  | Document of document  (** An OpenAPI document. *)
  | Path_item of document * string  (** Its document's path item, by name. *)
  | Parameter of document * string
  | Response of document * string
  | Schema_file of string * string
      (** A JSON Schema: its directory, [""] at specs/src's top, and its name,
          its [$id]'s too. *)
  | Table_schema of string * string
      (** The JSON Schema of the table of an area and a stem. *)
  | Table of string * string  (** A table, by its area and stem. *)
  | Case of layer * string
      (** A case of the corpus: its layer, whose directory holds it, and its
          name. *)

let document_directory = function Gateway -> "" | Archivist -> "archivist/"

let component_directory = function
  | Gateway -> "components/"
  | Archivist -> "archivist/"

let file = function
  | Document document -> document_directory document ^ "openapi.json"
  | Path_item (document, name) ->
      document_directory document ^ "paths/" ^ name ^ ".json"
  | Parameter (document, name) ->
      component_directory document ^ "parameters/" ^ name ^ ".json"
  | Response (document, name) ->
      component_directory document ^ "responses/" ^ name ^ ".json"
  | Schema_file ("", name) -> name ^ ".json"
  | Schema_file (directory, name) -> directory ^ "/" ^ name ^ ".json"
  | Table_schema (area, stem) -> schema_of (area ^ "/" ^ stem ^ ".json")
  | Table (area, stem) -> area ^ "/" ^ stem ^ ".json"
  | Case (layer, name) -> layer_directory layer ^ "/" ^ name ^ ".json"

(* The [$id] of what is at [place], if it is a JSON Schema. *)
let id place =
  match place with
  | Schema_file _ | Table_schema _ ->
      Some (Decode.base ^ Filename.basename (file place))
  | Document _ | Path_item _ | Parameter _ | Response _ | Table _ | Case _ ->
      None

(* The place of the file at [path] from specs/src, among [tables]: what [file]
   places there; none for a file nothing is placed at. *)
let of_file ~tables path =
  let name file = stem (Filename.basename file) in
  match String.split_on_char '/' path with
  | [ "openapi.json" ] -> Some (Document Gateway)
  | [ "archivist"; "openapi.json" ] -> Some (Document Archivist)
  | [ "paths"; file ] -> Some (Path_item (Gateway, name file))
  | [ "archivist"; "paths"; file ] -> Some (Path_item (Archivist, name file))
  | [ "components"; "parameters"; file ] ->
      Some (Parameter (Gateway, name file))
  | [ "archivist"; "parameters"; file ] ->
      Some (Parameter (Archivist, name file))
  | [ "components"; "responses"; file ] -> Some (Response (Gateway, name file))
  | [ "archivist"; "responses"; file ] -> Some (Response (Archivist, name file))
  | _ when List.mem path tables ->
      let area, stem = area_and_stem path in
      Some (Table (area, stem))
  | _ when Filename.check_suffix path ".json" -> (
      match List.find_opt (fun table -> schema_of table = path) tables with
      | Some table ->
          let area, stem = area_and_stem table in
          Some (Table_schema (area, stem))
      | None -> (
          match (Filename.basename path).[0] with
          | 'A' .. 'Z' ->
              let directory =
                match Filename.dirname path with "." -> "" | d -> d
              in
              Some (Schema_file (directory, name path))
          | _ -> None))
  | _ -> None

(* Every JSON file under [root], as a path from it. *)
let rec json_files root relative =
  let path = Filename.concat root relative in
  if Sys.is_directory path then
    List.concat_map
      (fun name ->
        json_files root (if relative = "" then name else relative ^ "/" ^ name))
      (sorted_entries path)
  else if Filename.check_suffix relative ".json" then [ relative ]
  else []

(* Each schema's [$id], as the JSON files under [root] state them at their
   roots ([Decode.ids]). Which files state one, and what, the reader holds. *)
let ids root =
  Decode.ids
    (List.filter_map
       (fun file ->
         match Decode.parse_file ~root file with
         | Ok (`Assoc members) -> (
             match List.assoc_opt "$id" members with
             | Some (`String id) -> Some (id, file)
             | _ -> None)
         | _ -> None)
       (json_files root ""))

(* [name], a file's stem or a directory's name, in snake case: the words of a
   name in PascalCase or in kebab case, joined by underscores. *)
let snake name =
  let upper c = c >= 'A' && c <= 'Z' in
  let lower c = (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') in
  let length = String.length name in
  let spelled = Buffer.create (length + 8) in
  String.iteri
    (fun i c ->
      if c = '-' then Buffer.add_char spelled '_'
      else (
        if
          upper c && i > 0
          && (lower name.[i - 1]
             || upper name.[i - 1]
                && i + 1 < length
                && name.[i + 1] >= 'a'
                && name.[i + 1] <= 'z')
        then Buffer.add_char spelled '_';
        Buffer.add_char spelled (Char.lowercase_ascii c)))
    name;
  Buffer.contents spelled

(* The name of the OCaml module that holds what the file at [path] holds: its
   stem, in snake case and capitalized. *)
let module_of path =
  String.capitalize_ascii (snake (stem (Filename.basename path)))
