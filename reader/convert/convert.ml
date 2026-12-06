(* convert.exe ROOT OUT: the Protocol checkout at ROOT, as the reader reads it,
   written as OCaml values with Author into OUT, each file of it a module:
   - OUT/schemas: each JSON Schema and each OpenAPI file of specs/src;
   - OUT/tables: each table of specs/src, its rows of its model's types;
   - OUT/corpus: each case of the conformance corpus, from conformance/.
   A module's path is its file's ([Places.module_of]). Each reference is
   written to the value it names, and only where Author, lowering it, writes
   it as the file does. What Author cannot state is refused, each refusal
   printed, and any fails the run. *)

let root, out =
  match Sys.argv with
  | [| _; root; out |] -> (root, out)
  | _ ->
      prerr_endline "usage: convert.exe ROOT OUT";
      exit 2

let or_exit = function
  | Ok value -> value
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let specs = Filename.concat root Repository.specs
let spec = or_exit (Spec.load specs)
let cases = or_exit (Corpus.all ~root)

let models =
  match Model.derive specs with
  | Ok models -> models
  | Error refusals ->
      List.iter prerr_endline refusals;
      exit 1

exception Unwritable of string

let fail fmt = Printf.ksprintf (fun message -> raise (Unwritable message)) fmt

(* Literals. *)

let string s =
  let spelled = Buffer.create (String.length s + 2) in
  Buffer.add_char spelled '"';
  String.iter
    (function
      | '"' -> Buffer.add_string spelled "\\\""
      | '\\' -> Buffer.add_string spelled "\\\\"
      | '\n' -> Buffer.add_string spelled "\\n"
      | '\t' -> Buffer.add_string spelled "\\t"
      | '\r' -> Buffer.add_string spelled "\\r"
      | c when Char.code c < 0x20 || Char.code c = 0x7f ->
          Printf.bprintf spelled "\\x%02x" (Char.code c)
      | c -> Buffer.add_char spelled c)
    s;
  Buffer.add_char spelled '"';
  Buffer.contents spelled

let int n = if n < 0 then Printf.sprintf "(%d)" n else string_of_int n

(* The shortest spelling that reads back as [f], with a point or an
   exponent, so OCaml reads it as a float. *)
let float f =
  let rec shortest precision =
    let spelled = Printf.sprintf "%.*g" precision f in
    if precision >= 17 || float_of_string spelled = f then spelled
    else shortest (precision + 1)
  in
  let spelled = shortest 1 in
  let spelled =
    if String.exists (fun c -> c = '.' || c = 'e') spelled then spelled
    else spelled ^ "."
  in
  if f < 0. || 1. /. f < 0. then "(" ^ spelled ^ ")" else spelled

let bool = string_of_bool
let list f xs = "[" ^ String.concat "; " (List.map f xs) ^ "]"
let pair f (key, value) = "(" ^ string key ^ ", " ^ f value ^ ")"
let option f = function None -> "None" | Some v -> "(Some " ^ f v ^ ")"

let record fields =
  "{ "
  ^ String.concat "; "
      (List.map (fun (label, value) -> label ^ " = " ^ value) fields)
  ^ " }"

let rec json : Yojson.Safe.t -> string = function
  | `Null -> "`Null"
  | `Bool b -> "(`Bool " ^ bool b ^ ")"
  | `Int n -> "(`Int " ^ int n ^ ")"
  | `Float f -> "(`Float " ^ float f ^ ")"
  | `String s -> "(`String " ^ string s ^ ")"
  | `List xs -> "(`List " ^ list json xs ^ ")"
  | `Assoc members -> "(`Assoc " ^ list (pair json) members ^ ")"
  | `Intlit n -> fail "holds the integer %s, which no OCaml int is" n

(* Libraries and their modules. A module is named by its file's stem
   (Places.module_of), and its file is beside the others of its library as it
   is in specs/src (or conformance/), less what is the library's own directory
   there, each directory in snake case. A flat library's modules name each
   other, so each has a name of its own in it; a qualified one's are named by
   nothing, so its modules are named by their paths too ([Places.module_of]
   of each directory, then the file's), and no two share one. *)

type library = {
  name : string;
  directory : string;
  within : string;
      (** The library's own directory, from where its files are. *)
  flat : bool;
  modules : (string, string list) Hashtbl.t;  (** Each file's module's path. *)
}

let library ?(within = "") ~flat name directory =
  { name; directory; within; flat; modules = Hashtbl.create 1024 }

let schemas = library ~flat:true "Definitions_schemas" "schemas"
let gateway = library ~flat:true "Definitions_gateway" "gateway"

let archivist =
  library ~flat:true ~within:"archivist/" "Definitions_archivist" "archivist"

let tables = library ~flat:false "Definitions_tables" "tables"

let corpus =
  library ~flat:false ~within:"conformance/" "Definitions_corpus" "corpus"

let refusals = ref []
let refuse file message = refusals := (file, message) :: !refusals

(* [file], less its library's own directory. *)
let within library file =
  if String.starts_with ~prefix:library.within file then
    String.sub file
      (String.length library.within)
      (String.length file - String.length library.within)
  else invalid_arg (file ^ " is outside " ^ library.within)

let register library file =
  let relative = within library file in
  let directories =
    match Filename.dirname relative with
    | "." -> []
    | directory -> String.split_on_char '/' directory
  in
  let module_path =
    (if library.flat then [] else List.map Places.module_of directories)
    @ [ Places.module_of relative ]
  in
  Hashtbl.iter
    (fun other other_path ->
      if other_path = module_path then
        refuse file ("is the module " ^ other ^ " is, of the same name"))
    library.modules;
  Hashtbl.replace library.modules file module_path

(* A qualified library's group of a module's name is refused: OCaml cannot
   tell them apart. *)
let groups_apart library =
  let paths =
    Hashtbl.fold (fun _ path paths -> path :: paths) library.modules []
  in
  Hashtbl.iter
    (fun file path ->
      List.iter
        (fun other ->
          let rec prefix a b =
            match (a, b) with
            | [], _ :: _ -> true
            | x :: a, y :: b when x = y -> prefix a b
            | _ -> false
          in
          if prefix path other then
            refuse file "is a module of the name of a group beside it")
        paths)
    library.modules

(* What a module opens: Xynolog_protocol_schema's modules. *)
let opened =
  Sys.readdir (Filename.concat root "reader/schema")
  |> Array.to_list
  |> List.filter (fun name -> Filename.check_suffix name ".ml")
  |> List.map (fun name ->
      String.capitalize_ascii (Filename.remove_extension name))

(* Where a value is written: its library and its file, from specs/src, where
   a reference it holds is resolved. *)
type context = { library : library; file : string }

(* The module of [target], a file of a flat library, as [context] writes it:
   by its name in its own library, and after its library's in another. *)
let module_named context target =
  let library =
    match
      List.find_opt
        (fun library -> Hashtbl.mem library.modules target)
        [ schemas; gateway; archivist ]
    with
    | Some library -> library
    | None -> fail "names %s, which no flat library holds" target
  in
  match Hashtbl.find library.modules target with
  | [ name ] when library != context.library -> library.name ^ "." ^ name
  | [ name ] when target = context.file -> fail "names %s, its own file" target
  | [ name ] when List.mem name opened ->
      fail "names %s as %s, which an open shadows" target name
  | [ name ] -> name
  | _ -> fail "names %s, which no flat library holds" target

(* References. *)

let place_of file =
  match Places.of_file ~tables:spec.table_files file with
  | Some place -> place
  | None -> fail "names %s, which nothing is placed at" file

let reference context (reference : Decode.reference) =
  if context.library == corpus then fail "holds a reference, as no case does";
  let target, fragment =
    match Decode.names spec.ids reference with
    | Some named -> named
    | None -> fail "names %s, which no schema states" reference.target
  in
  let written, lowered =
    if String.starts_with ~prefix:"#" reference.target then
      ("(Author.local " ^ string fragment ^ ")", "#" ^ fragment)
    else if String.starts_with ~prefix:Decode.base reference.target then
      let id =
        match Places.id (place_of target) with
        | Some id -> id
        | None -> fail "names %s by an $id, and it is no JSON Schema" target
      in
      let named = module_named context target in
      if fragment = "" then ("(Author.ref " ^ named ^ ".v)", id)
      else
        ( "(Author.ref_at " ^ named ^ ".v " ^ string fragment ^ ")",
          id ^ "#" ^ fragment )
    else
      match place_of target with
      | (Path_item _ | Parameter _ | Response _) when fragment = "" ->
          ( "(Author.file_ref " ^ module_named context target ^ ".v)",
            (Author.lowering.reference context.file ""
               { target; file = ""; pointer = "" })
              .target )
      | _ -> fail "names %s by its path, which file_ref cannot" reference.target
  in
  if lowered <> reference.target then
    fail "writes %s, which Author lowers as %s" reference.target lowered;
  written

(* JSON Schemas. *)

let type_name : Schema.type_name -> string = function
  | String -> "String"
  | Object -> "Object"
  | Integer -> "Integer"
  | Array -> "Array"
  | Boolean -> "Boolean"
  | Number -> "Number"
  | Null -> "Null"

let format : Schema.format -> string = function
  | Date_time -> "Date_time"
  | Uri -> "Uri"
  | Binary -> "Binary"

let literal : Schema.literal -> string = function
  | String_literal s -> "(String_literal " ^ string s ^ ")"
  | Int_literal n -> "(Int_literal " ^ int n ^ ")"
  | Bool_literal b -> "(Bool_literal " ^ bool b ^ ")"

let discriminator context ({ property_name; mapping } : Schema.discriminator) =
  let mapped (value, id) =
    match
      Decode.names spec.ids { target = id; file = context.file; pointer = "" }
    with
    | Some (target, "") when Places.id (place_of target) = Some id ->
        "(" ^ string value ^ ", " ^ module_named context target ^ ".v)"
    | _ -> fail "maps %s to %s, which is no JSON Schema's $id" value id
  in
  "(Author.discriminator "
  ^ (match mapping with
    | None -> ""
    | Some mapping -> "~mapping:" ^ list mapped mapping ^ " ")
  ^ string property_name ^ ")"

let rec schema context : Schema.t -> string = function
  | Boolean_schema b -> "(Boolean_schema " ^ bool b ^ ")"
  | Schema layer ->
      if layer.schema <> None || layer.id <> None then
        fail "states $schema or $id below its file's root";
      keywords context layer

and keywords context (layer : Schema.schema) =
  let keyword name f = Option.map (fun v -> "~" ^ name ^ ":" ^ f v) in
  let each = list (schema context) in
  let named = list (pair (schema context)) in
  let strings = list string in
  let unit () = "()" in
  let given =
    List.filter_map Fun.id
      [
        keyword "ref_" (reference context) layer.ref_;
        keyword "comment" string layer.comment;
        keyword "title" string layer.title;
        keyword "description" string layer.description;
        keyword "type_" (list type_name) layer.type_;
        keyword "format" format layer.format;
        keyword "enum" (list literal) layer.enum;
        keyword "const" literal layer.const;
        keyword "default" literal layer.default;
        keyword "examples" (list json) layer.examples;
        keyword "properties" named layer.properties;
        keyword "required" strings layer.required;
        keyword "additional_properties" (schema context)
          layer.additional_properties;
        keyword "unevaluated_properties" (schema context)
          layer.unevaluated_properties;
        keyword "property_names" (schema context) layer.property_names;
        keyword "min_properties" int layer.min_properties;
        keyword "max_properties" int layer.max_properties;
        keyword "items" (schema context) layer.items;
        keyword "min_items" int layer.min_items;
        keyword "max_items" int layer.max_items;
        keyword "unique_items" bool layer.unique_items;
        keyword "min_length" int layer.min_length;
        keyword "max_length" int layer.max_length;
        keyword "pattern" string layer.pattern;
        keyword "minimum" float layer.minimum;
        keyword "maximum" float layer.maximum;
        keyword "all_of" each layer.all_of;
        keyword "any_of" each layer.any_of;
        keyword "one_of" each layer.one_of;
        keyword "not_" (schema context) layer.not_;
        keyword "discriminator" (discriminator context) layer.discriminator;
        keyword "defs" named layer.defs;
        keyword "codes" strings layer.codes;
        keyword "type_parameters" strings layer.type_parameters;
        keyword "type_parameter" string layer.type_parameter;
        keyword "sdk_error" unit layer.sdk_error;
        keyword "stream" unit layer.stream;
        keyword "source" unit layer.source;
        keyword "held" unit layer.held;
      ]
  in
  "(Author.schema " ^ String.concat " " given ^ " ())"

(* A JSON Schema's file: its root states its place's $schema and $id, which
   Author states of a placed schema. *)
let schema_file context place : Schema.t -> string = function
  | Boolean_schema _ -> fail "is a boolean schema"
  | Schema layer ->
      if layer.schema <> Some () then fail "states no $schema";
      if layer.id <> Places.id place then fail "states an $id not its place's";
      let body = keywords context { layer with schema = None; id = None } in
      (match place with
        | Schema_file (directory, name) when directory ^ "/" = Places.components
          ->
            "Author.component " ^ string name
        | Schema_file (directory, name) ->
            "Author.schema_file " ^ string directory ^ " " ^ string name
        | Table_schema (area, stem) ->
            "Author.table_schema " ^ string area ^ " " ^ string stem
        | _ -> fail "is placed as no JSON Schema")
      ^ " " ^ body

(* OpenAPI. *)

let or_ref context f = function
  | Openapi.Ref r -> "(Ref " ^ reference context r ^ ")"
  | Inline value -> "(Inline " ^ f value ^ ")"

let rec limit = function
  | Openapi.Count n -> "(Count " ^ int n ^ ")"
  | Unlimited -> "Unlimited"
  | Limits named -> "(Limits " ^ limits named ^ ")"

and limits named = list (pair limit) named

let location : Openapi.location -> string = function
  | Path -> "Path"
  | Query -> "Query"
  | Header -> "Header"

let parameter context (p : Openapi.parameter) =
  record
    [
      ("name", string p.name);
      ("in_", location p.in_);
      ("required", bool p.required);
      ("description", option string p.description);
      ("schema", schema context p.schema);
    ]

let content context =
  list
    (pair (fun (media_type : Openapi.media_type) ->
         record [ ("schema", schema context media_type.schema) ]))

let response context (r : Openapi.response) =
  record
    [
      ("description", string r.description);
      ( "headers",
        option
          (list
             (pair (fun (header : Openapi.header) ->
                  record
                    [
                      ("description", string header.description);
                      ("schema", schema context header.schema);
                    ])))
          r.headers );
      ("content", option (content context) r.content);
    ]

let operation context (o : Openapi.operation) =
  record
    [
      ("operation_id", string o.operation_id);
      ("summary", string o.summary);
      ("description", string o.description);
      ("tags", option (list string) o.tags);
      ("security", list (list (pair (list string))) o.security);
      ( "parameters",
        option (list (or_ref context (parameter context))) o.parameters );
      ( "request_body",
        option
          (fun (body : Openapi.request_body) ->
            record
              [
                ("required", bool body.required);
                ("content", content context body.content);
              ])
          o.request_body );
      ("responses", list (pair (or_ref context (response context))) o.responses);
      ("limits", option limits o.limits);
    ]

let path_item context (item : Openapi.path_item) =
  record
    [
      ("get", option (operation context) item.get);
      ("put", option (operation context) item.put);
      ("post", option (operation context) item.post);
    ]

let security_scheme : Openapi.security_scheme -> string = function
  | Http { scheme; bearer_format; description; limits = named } ->
      "(Http "
      ^ record
          [
            ("scheme", string scheme);
            ("bearer_format", string bearer_format);
            ("description", option string description);
            ("limits", option limits named);
          ]
      ^ ")"
  | Api_key { in_; name; description } ->
      "(Api_key "
      ^ record
          [
            ("in_", location in_);
            ("name", string name);
            ("description", string description);
          ]
      ^ ")"

let document context (d : Openapi.document) =
  let references = list (pair (reference context)) in
  record
    [
      ( "info",
        record
          [
            ("title", string d.info.title);
            ("version", string d.info.version);
            ("description", string d.info.description);
            ( "license",
              record
                [
                  ("name", string d.info.license.name);
                  ("url", string d.info.license.url);
                ] );
          ] );
      ( "servers",
        list
          (fun (server : Openapi.server) ->
            record
              [
                ("url", string server.url);
                ("description", string server.description);
                ( "variables",
                  list
                    (pair (fun (variable : Openapi.server_variable) ->
                         record [ ("default", string variable.default) ]))
                    server.variables );
              ])
          d.servers );
      ("limits", limits d.limits);
      ("paths", references d.paths);
      ( "components",
        record
          [
            ( "security_schemes",
              list (pair security_scheme) d.components.security_schemes );
            ("parameters", option references d.components.parameters);
            ("responses", option references d.components.responses);
            ("schemas", references d.components.schemas);
          ] );
    ]

let document_name : Places.document -> string = function
  | Gateway -> "Gateway"
  | Archivist -> "Archivist"

(* Tables and corpus cases: each value as its model types it, printed from
   the JSON it encodes to. *)

let decl decls name =
  match
    List.find_opt
      (function
        | Model.Record (n, _) | Enum (n, _) | Variant (n, _) -> n = name)
      decls
  with
  | Some decl -> decl
  | None -> fail "its model declares no %s" name

let kind : Yojson.Safe.t -> string = function
  | `Null -> "Null"
  | `Bool _ -> "Bool"
  | `Int _ | `Intlit _ -> "Int"
  | `Float _ -> "Number"
  | `String _ -> "String"
  | `List _ -> "Array"
  | `Assoc _ -> "Object"

(* The case of a variant its decoder reads [v] as ([Decode.one_of]). *)
let case_of (cases : Model.case list) (v : Yojson.Safe.t) =
  let objects =
    List.filter_map
      (fun (c : Model.case) ->
        match c.dispatch with
        | Object { required; stated; fixed } -> Some (c, required, stated, fixed)
        | Kind _ -> None)
      cases
  in
  match v with
  | `Assoc members when objects <> [] -> (
      let has (_, required, _, fixed) =
        List.for_all (fun name -> List.mem_assoc name members) required
        && List.for_all
             (fun (name, fixed) ->
               match List.assoc_opt name members with
               | Some found -> Yojson.Safe.equal found fixed
               | None -> true)
             fixed
      in
      let states (_, _, stated, _) =
        List.for_all (fun (name, _) -> List.mem name stated) members
      in
      match List.filter has objects with
      | [ (c, _, _, _) ] -> c
      | [] -> fail "is none of its variant's cases"
      | several -> (
          match List.filter states several with
          | [ (c, _, _, _) ] -> c
          | _ -> fail "is more than one of its variant's cases"))
  | _ -> (
      match
        List.find_opt
          (fun (c : Model.case) ->
            match c.dispatch with
            | Kind kinds -> List.mem (kind v) kinds
            | Object _ -> false)
          cases
      with
      | Some c -> c
      | None -> fail "is none of its variant's cases")

let constant : Yojson.Safe.t -> string = function
  | `String s -> string s
  | `Int n -> int n
  | `Float f -> float f
  | `Bool b -> bool b
  | v -> fail "is the constant %s, of no scalar type" (Yojson.Safe.to_string v)

let rec value context decls (ty : Model.ty) (v : Yojson.Safe.t) =
  match (ty, v) with
  | String, `String s -> string s
  | Int, `Int n -> int n
  | Float, `Float f -> float f
  | Bool, `Bool b -> bool b
  | Json, v -> json v
  | Json_schema, v -> (
      match Decode.run ~file:context.file v Schema.decode with
      | Ok decoded -> schema context decoded
      | Error e -> fail "holds a schema its reader refuses: %s" e.message)
  | Reference, `String target ->
      reference context { target; file = context.file; pointer = "" }
  | Constant c, v when Yojson.Safe.equal c v -> constant c
  | List ty, `List vs -> list (value context decls ty) vs
  | Map (keys, values), `Assoc members ->
      list
        (fun (key, v) ->
          "(" ^ map_key decls keys key ^ ", "
          ^ value context decls values v
          ^ ")")
        members
  | Nullable _, `Null -> "None"
  | Nullable ty, v -> "(Some " ^ value context decls ty v ^ ")"
  | Named name, v -> named context decls name v
  | _ -> fail "holds %s where its model has another type" (kind v)

and map_key decls (keys : Model.ty) key =
  match keys with
  | String -> string key
  | Named name -> enum_constructor decls name key
  | _ -> fail "a map's key of neither a string's nor an enum's type"

and enum_constructor decls name key =
  match decl decls name with
  | Enum (_, cases) -> (
      match List.find_opt (fun (_, value) -> value = key) cases with
      | Some (constructor, _) -> constructor
      | None -> fail "%s is none of %s's values" key name)
  | _ -> fail "%s is no enum" name

and named context decls name v =
  match (decl decls name, v) with
  | Record (_, []), `Assoc [] -> "()"
  | Record (_, fields), `Assoc members ->
      List.iter
        (fun (key, _) ->
          if not (List.exists (fun (f : Model.field) -> f.key = key) fields)
          then fail "holds %s, which %s has no field for" key name)
        members;
      let held =
        List.filter_map
          (fun (f : Model.field) ->
            match (List.assoc_opt f.key members, f.ty, f.required) with
            | Some v, Constant c, true when Yojson.Safe.equal c v -> None
            | Some v, Constant c, false when Yojson.Safe.equal c v ->
                Some (f.label, "(Some ())")
            | Some _, Constant _, _ -> fail "is not %s's constant" f.key
            | Some v, _, true -> Some (f.label, value context decls f.ty v)
            | Some v, _, false ->
                Some (f.label, "(Some " ^ value context decls f.ty v ^ ")")
            | None, _, false -> Some (f.label, "None")
            | None, _, true -> fail "lacks %s, which %s requires" f.key name)
          fields
      in
      if held = [] then "()" else record held
  | Enum _, `String key -> enum_constructor decls name key
  | Variant (_, cases), v -> (
      let c = case_of cases v in
      match c.payload with
      | Constant expected when Yojson.Safe.equal expected v -> c.name
      | Constant _ -> fail "is not %s's constant" c.name
      | payload when Model.holds_nothing decls payload ->
          ignore (value context decls payload v : string);
          c.name
      | payload -> "(" ^ c.name ^ " " ^ value context decls payload v ^ ")")
  | _ -> fail "holds %s where %s is" (kind v) name

(* Writing. *)

let written = ref 0

let write library ~file text =
  let relative = within library file in
  let path =
    List.fold_left Filename.concat
      (Filename.concat out library.directory)
      (match Filename.dirname relative with
      | "." -> []
      | directory -> List.map Places.snake (String.split_on_char '/' directory))
    ^ "/"
    ^ String.uncapitalize_ascii (Places.module_of relative)
    ^ ".ml"
  in
  let rec made directory =
    if not (Sys.file_exists directory) then (
      made (Filename.dirname directory);
      Sys.mkdir directory 0o755)
  in
  made (Filename.dirname path);
  Out_channel.with_open_bin path (fun channel ->
      Out_channel.output_string channel text);
  incr written

let converted library ~file ~opens print =
  match print { library; file } with
  | text ->
      write library ~file
        (String.concat "" (List.map (fun name -> "open " ^ name ^ "\n") opens)
        ^ "\nlet v = " ^ text ^ "\n")
  | exception Unwritable message -> refuse file message

(* The flat library a file of specs/src is in, by its place. *)
let library_of file : Places.place option -> library = function
  | Some (Document Gateway | Path_item (Gateway, _) | Parameter (Gateway, _))
  | Some (Response (Gateway, _)) ->
      gateway
  | Some
      ( Document Archivist
      | Path_item (Archivist, _)
      | Parameter (Archivist, _)
      | Response (Archivist, _) ) ->
      archivist
  | Some (Schema_file _ | Table_schema _) -> schemas
  | Some (Table _ | Case _) | None ->
      invalid_arg (file ^ " is placed in no flat library")

let () =
  let placed =
    [
      ("openapi.json", `Document spec.gateway);
      ("archivist/openapi.json", `Document spec.archivist);
    ]
    @ List.map (fun (file, v) -> (file, `Path_item v)) spec.path_items
    @ List.map (fun (file, v) -> (file, `Parameter v)) spec.parameters
    @ List.map (fun (file, v) -> (file, `Response v)) spec.responses
    @ List.map (fun (file, v) -> (file, `Schema v)) spec.schemas
    |> List.map (fun (file, value) ->
        let place = Places.of_file ~tables:spec.table_files file in
        (file, place, library_of file place, value))
  in
  let encoded = Tables.encode spec.tables in
  List.iter (fun (file, _, library, _) -> register library file) placed;
  List.iter (fun (file, _) -> register tables file) encoded;
  List.iter (fun (case : Corpus.case) -> register corpus case.file) cases;
  groups_apart tables;
  groups_apart corpus;
  if !refusals = [] then (
    List.iter
      (fun (file, place, library, value) ->
        converted library ~file ~opens:[ "Xynolog_protocol_schema" ]
          (fun context ->
            match (place, value) with
            | Some (Places.Document d), `Document v ->
                "Author.document " ^ document_name d ^ " " ^ document context v
            | Some (Path_item (d, name)), `Path_item v ->
                "Author.path_item " ^ document_name d ^ " " ^ string name ^ " "
                ^ path_item context v
            | Some (Parameter (d, name)), `Parameter v ->
                "Author.parameter " ^ document_name d ^ " " ^ string name ^ " "
                ^ parameter context v
            | Some (Response (d, name)), `Response v ->
                "Author.response " ^ document_name d ^ " " ^ string name ^ " "
                ^ response context v
            | Some ((Schema_file _ | Table_schema _) as place), `Schema v ->
                schema_file context place v
            | _ -> fail "is placed as another kind than the reader read"))
      placed;
    List.iter
      (fun (file, table) ->
        match
          List.find_opt (fun (m : Model.model) -> m.path = file) models.tables
        with
        | None -> refuse file "has no model"
        | Some model ->
            let area, stem = Places.area_and_stem file in
            converted tables ~file
              ~opens:
                [
                  "Xynolog_protocol_schema";
                  "Xynolog_protocol.Tables."
                  ^ String.capitalize_ascii model.model_name;
                ]
              (fun context ->
                "Author.table " ^ string area ^ " " ^ string stem ^ " ~stamp "
                ^ value context model.decls (Named "t") table))
      encoded;
    let case_model =
      List.find
        (fun (m : Model.model) ->
          m.model_name = Places.corpus_model_of Places.corpus_case)
        models.harness
    in
    List.iter
      (fun (case : Corpus.case) ->
        converted corpus ~file:case.file
          ~opens:[ "Xynolog_protocol_schema"; "Xynolog_protocol.Corpus.Case" ]
          (fun context ->
            "Author.case "
            ^ string (Filename.dirname case.file)
            ^ " " ^ string case.name ^ " "
            ^ value context case_model.decls (Named "t") (Corpus.encode case)))
      cases);
  match List.rev !refusals with
  | [] -> Printf.printf "Wrote %d modules into %s\n" !written out
  | refused ->
      List.iter
        (fun (file, message) -> Printf.eprintf "%s: %s\n" file message)
        refused;
      Printf.eprintf "%d refusals\n" (List.length refused);
      exit 1
