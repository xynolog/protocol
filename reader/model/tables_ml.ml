(* Each table's model (Model), and the conformance harness's
   (Places.harness_models), written as OCaml: the text of tables.ml.

   Each table is a module named as its schema (Places.model_of), of types,
   strict decoders, the encoders that write what they read, and [stamp], which
   walks a value as its file holds it ([Author.visit]); its own model [t],
   [decode], [encode] and [stamp] last. Then [t], every table's model, [load],
   which decodes each table through its own, [encode], each table's file and
   the table as it holds it, and [stamp], each table walked as its file holds
   it. *)

open Xynolog_protocol_schema
open Model

(* Printing. A type's decoder has its name, but a table's own, [decode]. *)
let decoder_name = function "t" -> "decode" | name -> name

(* A constant's type, which holds it. *)
let constant_type : Yojson.Safe.t -> ty = function
  | `String _ -> String
  | `Int _ -> Int
  | `Float _ -> Float
  | `Bool _ -> Bool
  | v ->
      invalid_arg
        ("a constant of no scalar type, which no table states: "
       ^ Yojson.Safe.to_string v)

(* A constant as an OCaml expression of its type. *)
let constant_expr : Yojson.Safe.t -> string = function
  | `String s -> Printf.sprintf "%S" s
  | `Int n -> Printf.sprintf "(%d)" n
  | `Float f -> Printf.sprintf "(%h)" f
  | `Bool b -> string_of_bool b
  | v -> invalid_arg (Yojson.Safe.to_string v)

(* What checks that a value is the constant, as a decoder of unit. *)
let check = function
  | `String s -> Printf.sprintf "(Decode.literal %S)" s
  | v ->
      Printf.sprintf "(Decode.constant (Yojson.Safe.from_string %S))"
        (Yojson.Safe.to_string v)

let rec type_expr = function
  | String -> "string"
  | Int -> "int"
  | Float -> "float"
  | Bool -> "bool"
  | Json -> "Yojson.Safe.t"
  | Json_schema -> "Schema.t"
  | Reference -> "Decode.reference"
  | Constant v -> type_expr (constant_type v)
  | List t -> "(" ^ type_expr t ^ ") list"
  | Map (keys, values) ->
      "(" ^ type_expr keys ^ " * " ^ type_expr values ^ ") list"
  | Nullable t -> "(" ^ type_expr t ^ ") option"
  | Named n -> n

let rec decoder = function
  | String -> "Decode.string"
  | Int -> "Decode.int"
  | Float -> "Decode.number"
  | Bool -> "Decode.bool"
  | Json -> "Decode.json"
  | Json_schema -> "Schema.decode"
  | Reference -> "Decode.reference"
  | Constant v ->
      Printf.sprintf "(fun cursor -> %s cursor; %s)" (check v) (constant_expr v)
  | List t -> "(Decode.list " ^ decoder t ^ ")"
  | Map (String, values) -> "(Decode.map " ^ decoder values ^ ")"
  | Map (keys, values) ->
      "(Decode.map_by " ^ decoder keys ^ " " ^ decoder values ^ ")"
  | Nullable t -> "(Decode.nullable " ^ decoder t ^ ")"
  | Named n -> decoder_name n

(* A type's encoder is its name after encode_, but a table's own, [encode]. *)
let encoder_name = function "t" -> "encode" | name -> "encode_" ^ name

(* A JSON value as an OCaml expression of it. *)
let json_expr v =
  Printf.sprintf "(Yojson.Safe.from_string %S)" (Yojson.Safe.to_string v)

(* What writes a value of the type as the JSON its decoder reads. *)
let rec encoder = function
  | String -> "(fun v -> `String v)"
  | Int -> "(fun v -> `Int v)"
  | Float -> "(fun v -> `Float v)"
  | Bool -> "(fun v -> `Bool v)"
  | Json -> "Fun.id"
  | Json_schema -> "Schema.encode"
  | Reference -> "(fun (r : Decode.reference) -> `String r.target)"
  | Constant v -> encoder (constant_type v)
  | List t -> "(fun vs -> `List (List.map " ^ encoder t ^ " vs))"
  | Map (keys, values) ->
      Printf.sprintf
        "(fun pairs -> `Assoc (List.map (fun (k, v) -> (%s k, %s v)) pairs))"
        (key keys) (encoder values)
  | Nullable t -> "(Option.fold ~none:`Null ~some:" ^ encoder t ^ ")"
  | Named n -> encoder_name n

(* What writes a map's key as the member name its decoder reads. *)
and key = function
  | String -> "Fun.id"
  | Named n -> n ^ "_value"
  | ty ->
      invalid_arg
        ("a map's key of neither a string's nor an enum's type: " ^ type_expr ty)

let strings xs =
  "[" ^ String.concat "; " (List.map (Printf.sprintf "%S") xs) ^ "]"

let print_decl decls buffer = function
  | Record (name, fields) ->
      let held = List.filter holds_value fields in
      let checked =
        List.filter_map
          (fun f ->
            match f.ty with
            | Constant v when f.required ->
                Some
                  (Printf.sprintf "Decode.required o %S %s;\n      " f.key
                     (check v))
            | _ -> None)
          fields
      in
      if held = [] then
        Printf.bprintf buffer
          "type %s = unit\n\n\
           let %s =\n\
          \  Decode.obj (fun %s : %s ->\n\
          \      %s())\n\n"
          name (decoder_name name)
          (if checked = [] then "_" else "o")
          name (String.concat "" checked)
      else (
        Printf.bprintf buffer "type %s = {\n" name;
        List.iter
          (fun f ->
            Printf.bprintf buffer "  %s : %s;\n" f.label
              (match f.ty with
              | Constant _ -> "unit option"
              | ty when f.required -> type_expr ty
              | ty -> "(" ^ type_expr ty ^ ") option"))
          held;
        Printf.bprintf buffer
          "}\n\nlet %s =\n  Decode.obj (fun o : %s ->\n    %s{\n"
          (decoder_name name) name (String.concat "" checked);
        List.iter
          (fun f ->
            Printf.bprintf buffer "      %s = Decode.%s o %S %s;\n" f.label
              (if f.required then "required" else "optional")
              f.key
              (match f.ty with Constant v -> check v | ty -> decoder ty))
          held;
        Printf.bprintf buffer "    })\n\n");
      Printf.bprintf buffer
        "let %s (%s : %s) : Yojson.Safe.t =\n\
        \  `Assoc (List.filter_map Fun.id [\n"
        (encoder_name name)
        (if held = [] then "()" else "v")
        name;
      List.iter
        (fun f ->
          match f.ty with
          | Constant v when f.required ->
              Printf.bprintf buffer "    Some (%S, %s);\n" f.key (json_expr v)
          | Constant v ->
              Printf.bprintf buffer
                "    Option.map (fun () -> (%S, %s)) v.%s;\n" f.key
                (json_expr v) f.label
          | ty when f.required ->
              Printf.bprintf buffer "    Some (%S, %s v.%s);\n" f.key
                (encoder ty) f.label
          | ty ->
              Printf.bprintf buffer
                "    Option.map (fun x -> (%S, %s x)) v.%s;\n" f.key
                (encoder ty) f.label)
        fields;
      Printf.bprintf buffer "  ])\n\n";
      (* Each constant the record requires, which it does not hold, stated
         once. *)
      List.iter
        (fun f ->
          match f.ty with
          | Constant v when f.required ->
              Printf.bprintf buffer "let %s_%s = %s\n\n" name f.label
                (constant_expr v)
          | _ -> ())
        fields
  | Enum (name, cases) ->
      Printf.bprintf buffer "type %s = %s\n\n" name
        (String.concat " | " (List.map fst cases));
      Printf.bprintf buffer "let %s = Decode.enum [ %s ]\n\n" name
        (String.concat "; "
           (List.map (fun (c, v) -> Printf.sprintf "(%S, %s)" v c) cases));
      Printf.bprintf buffer "let %s_value = function %s\n\n" name
        (String.concat " | "
           (List.map (fun (c, v) -> Printf.sprintf "%s -> %S" c v) cases));
      Printf.bprintf buffer "let %s_all = [ %s ]\n\n" name
        (String.concat "; " (List.map fst cases));
      Printf.bprintf buffer
        "let %s (v : %s) : Yojson.Safe.t = `String (%s_value v)\n\n"
        (encoder_name name) name name
  | Variant (name, cases) ->
      Printf.bprintf buffer "type %s =\n" name;
      List.iter
        (fun c ->
          if holds_nothing decls c.payload then
            Printf.bprintf buffer "  | %s\n" c.name
          else
            Printf.bprintf buffer "  | %s of %s\n" c.name (type_expr c.payload))
        cases;
      let build c =
        match c.payload with
        | Constant v ->
            Printf.sprintf "(fun cursor -> %s cursor; %s)" (check v) c.name
        | ty when holds_nothing decls ty ->
            Printf.sprintf "(fun cursor -> %s cursor; %s)" (decoder ty) c.name
        | ty ->
            Printf.sprintf "(fun cursor -> %s (%s cursor))" c.name (decoder ty)
      in
      let objects =
        List.filter
          (fun c -> match c.dispatch with Object _ -> true | Kind _ -> false)
          cases
      in
      Printf.bprintf buffer
        "\nlet %s cursor =\n  match Decode.kind cursor with\n" name;
      if objects <> [] then (
        Printf.bprintf buffer "  | Decode.Object ->\n      Decode.one_of [\n";
        List.iter
          (fun c ->
            match c.dispatch with
            | Object { required; stated; fixed } ->
                Printf.bprintf buffer
                  "        { Decode.required = %s; stated = %s; fixed = [%s]; \
                   decode = %s };\n"
                  (strings required) (strings stated)
                  (String.concat "; "
                     (List.map
                        (fun (k, v) ->
                          Printf.sprintf "(%S, Yojson.Safe.from_string %S)" k
                            (Yojson.Safe.to_string v))
                        fixed))
                  (build c)
            | Kind _ -> ())
          objects;
        Printf.bprintf buffer "      ] cursor\n");
      List.iter
        (fun c ->
          match c.dispatch with
          | Kind ks ->
              Printf.bprintf buffer "  | %s -> %s cursor\n"
                (String.concat " | " (List.map (fun k -> "Decode." ^ k) ks))
                (build c)
          | Object _ -> ())
        cases;
      Printf.bprintf buffer
        "  | _ -> Decode.refuse cursor \"is none of the oneOf's members\"\n\n";
      Printf.bprintf buffer "let %s : %s -> Yojson.Safe.t = function\n"
        (encoder_name name) name;
      List.iter
        (fun c ->
          match c.payload with
          | Constant v ->
              Printf.bprintf buffer "  | %s -> %s\n" c.name (json_expr v)
          | ty when holds_nothing decls ty ->
              Printf.bprintf buffer "  | %s -> %s ()\n" c.name (encoder ty)
          | ty -> Printf.bprintf buffer "  | %s v -> %s v\n" c.name (encoder ty))
        cases;
      Buffer.add_string buffer "\n"

(* Stamping. A type's stamper walks a value of it as its file holds it,
   giving its visit each reference and each JSON Schema it holds, with the
   file and the JSON Pointer each is at. A type holds a reference when it is
   one, a JSON Schema, or is made of what holds one; a type that holds none
   has no stamper, but a model's own [t], whose [stamp] is the identity. *)
let stamper_name = function "t" -> "stamp" | name -> "stamp_" ^ name

(* Whether a value of a type of [decls] holds a reference: [decls] are each
   after what they name. *)
let holding decls =
  let found = Hashtbl.create 16 in
  let rec holds = function
    | Reference | Json_schema -> true
    | String | Int | Float | Bool | Json | Constant _ -> false
    | List t | Nullable t -> holds t
    | Map (_, values) -> holds values
    | Named name -> Hashtbl.mem found name
  in
  List.iter
    (function
      | Record (name, fields) ->
          if List.exists (fun f -> holds f.ty) fields then
            Hashtbl.replace found name ()
      | Enum _ -> ()
      | Variant (name, cases) ->
          if List.exists (fun c -> holds c.payload) cases then
            Hashtbl.replace found name ())
    decls;
  holds

let rec stamper = function
  | Reference -> "visit.Author.reference"
  | Json_schema -> "(Author.stamp_schema visit)"
  | List t ->
      Printf.sprintf
        "(fun file pointer vs -> List.mapi (fun i v -> %s file (pointer ^ \
         \"/\" ^ string_of_int i) v) vs)"
        (stamper t)
  | Map (keys, values) ->
      Printf.sprintf
        "(fun file pointer pairs -> List.map (fun (k, v) -> (k, %s file \
         (pointer ^ \"/\" ^ Decode.escape (%s k)) v)) pairs)"
        (stamper values) (key keys)
  | Nullable t ->
      Printf.sprintf "(fun file pointer -> Option.map (%s file pointer))"
        (stamper t)
  | Named name -> Printf.sprintf "(%s visit)" (stamper_name name)
  | (String | Int | Float | Bool | Json | Constant _) as ty ->
      invalid_arg
        ("a type that holds no reference has no stamper: " ^ type_expr ty)

let print_stamp holds buffer = function
  | Record (name, fields) when List.exists (fun f -> holds f.ty) fields ->
      let held = List.filter (fun f -> holds f.ty) fields in
      Printf.bprintf buffer
        "let %s (visit : Author.visit) file pointer (v : %s) : %s =\n  { %s"
        (stamper_name name) name name
        (if List.length held = List.length (List.filter holds_value fields) then
           ""
         else "v with ");
      List.iter
        (fun f ->
          let at =
            Printf.sprintf "(pointer ^ %S)" ("/" ^ Decode.escape f.key)
          in
          if f.required then
            Printf.bprintf buffer "%s = %s file %s v.%s; " f.label
              (stamper f.ty) at f.label
          else
            Printf.bprintf buffer "%s = Option.map (%s file %s) v.%s; " f.label
              (stamper f.ty) at f.label)
        held;
      Buffer.add_string buffer "}\n\n"
  | Variant (name, cases) when List.exists (fun c -> holds c.payload) cases ->
      Printf.bprintf buffer
        "let %s (visit : Author.visit) file pointer : %s -> %s = function\n"
        (stamper_name name) name name;
      List.iter
        (fun c ->
          if holds c.payload then
            Printf.bprintf buffer "  | %s v -> %s (%s file pointer v)\n" c.name
              c.name (stamper c.payload))
        cases;
      if not (List.for_all (fun c -> holds c.payload) cases) then
        Buffer.add_string buffer "  | v -> v\n";
      Buffer.add_string buffer "\n"
  | Record ("t", _) | Variant ("t", _) | Enum ("t", _) ->
      Buffer.add_string buffer
        "let stamp (_ : Author.visit) (_ : string) (_ : string) (v : t) = v\n\n"
  | Record _ | Variant _ | Enum _ -> ()

let write { tables; harness } =
  let buffer = Buffer.create (1 lsl 20) in
  Buffer.add_string buffer
    "(* Every table's model, derived from its schema by reader/derive. *)\n\n";
  List.iter
    (fun m ->
      Printf.bprintf buffer "module %s = struct\n"
        (String.capitalize_ascii m.model_name);
      Printf.bprintf buffer "  (* %s, by %s *)\n\n" m.path m.schema;
      List.iter (print_decl m.decls buffer) m.decls;
      List.iter (print_stamp (holding m.decls) buffer) m.decls;
      Buffer.add_string buffer "end\n\n")
    tables;
  (* Each model of the conformance harness's files, the corpus's and the
     manifest's: a module of the types its schema gives, its own [t] and
     [decode] last, though it is no table's. *)
  List.iter
    (fun m ->
      Printf.bprintf buffer "module %s = struct\n"
        (String.capitalize_ascii m.model_name);
      Printf.bprintf buffer "  (* %s, the conformance harness's *)\n\n" m.path;
      List.iter (print_decl m.decls buffer) m.decls;
      List.iter (print_stamp (holding m.decls) buffer) m.decls;
      Buffer.add_string buffer "end\n\n")
    harness;
  let derived = List.map (fun m -> (m.path, m.model_name)) tables in
  Buffer.add_string buffer "type t = {\n";
  List.iter
    (fun (_, model) ->
      Printf.bprintf buffer "  %s : %s.t;\n" model
        (String.capitalize_ascii model))
    derived;
  Buffer.add_string buffer "}\n\n";
  Buffer.add_string buffer
    "type loader = { table : 'a. string -> (Decode.cursor -> 'a) -> ('a, \
     Decode.error list) result }\n\n\
     let ( let+ ) result f = Result.map f result\n\n\
     let ( and+ ) a b =\n\
    \  match (a, b) with\n\
    \  | Ok a, Ok b -> Ok (a, b)\n\
    \  | Error e, Ok _ | Ok _, Error e -> Error e\n\
    \  | Error a, Error b -> Error (a @ b)\n\n\
     let files = [ ";
  Buffer.add_string buffer
    (String.concat "; "
       (List.map (fun (table, _) -> Printf.sprintf "%S" table) derived));
  Buffer.add_string buffer " ]\n\nlet load { table } =\n";
  List.iteri
    (fun i (table, model) ->
      Printf.bprintf buffer "  %s %s = table %S %s.decode\n"
        (if i = 0 then "let+" else "and+")
        model table
        (String.capitalize_ascii model))
    derived;
  Printf.bprintf buffer "  in\n  { %s }\n"
    (String.concat "; " (List.map snd derived));
  Buffer.add_string buffer
    "\n\
     (* Each table's file, and the table as its file holds it. *)\n\
     let encode tables =\n\
    \  [\n";
  List.iter
    (fun (table, model) ->
      Printf.bprintf buffer "    (%S, %s.encode tables.%s);\n" table
        (String.capitalize_ascii model)
        model)
    derived;
  Buffer.add_string buffer "  ]\n";
  Buffer.add_string buffer
    "\n\
     (* Each table, walked as its file holds it. *)\n\
     let stamp visit tables =\n\
    \  {\n";
  List.iter
    (fun (table, model) ->
      Printf.bprintf buffer "    %s = %s.stamp visit %S \"\" tables.%s;\n" model
        (String.capitalize_ascii model)
        table model)
    derived;
  Buffer.add_string buffer "  }\n";
  Buffer.contents buffer
