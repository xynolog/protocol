(* Protocol written as OCaml values. A value is placed where its file is; its
   references are written as though in a file at specs/src's top until it is
   lowered, which writes each in the value's own file, where it is there. *)

type visit = {
  reference : string -> string -> Decode.reference -> Decode.reference;
  schema : string -> string -> Schema.t -> unit;
}

type 'a placed = {
  place : Places.place;
  value : 'a;
  stamp : visit -> string -> string -> 'a -> 'a;
}

let place placed = placed.place
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

(* [path], from specs/src, as a path from [file]'s directory. *)
let from file path =
  let directory =
    match Filename.dirname file with
    | "." -> []
    | directory -> String.split_on_char '/' directory
  in
  let rec shared directory path =
    match (directory, path) with
    | d :: directory, p :: path when d = p -> shared directory path
    | rest -> rest
  in
  let up, down = shared directory (String.split_on_char '/' path) in
  String.concat "/" (List.map (fun _ -> "..") up @ down)

let lowering =
  {
    reference =
      (fun file pointer (reference : Decode.reference) ->
        let target = reference.target in
        if
          String.starts_with ~prefix:Decode.base target
          || String.starts_with ~prefix:"#" target
        then { Decode.target; file; pointer }
        else
          {
            Decode.target = from file (Decode.relative reference.file target);
            file;
            pointer;
          });
    schema = (fun _ _ _ -> ());
  }

let checking found =
  let at file pointer =
    List.iter (fun (under, message) ->
        found { Decode.file; pointer = pointer ^ under; message })
  in
  {
    reference =
      (fun file pointer (reference : Decode.reference) ->
        at file pointer (Decode.empty_string "" reference.target);
        reference);
    schema =
      (fun file pointer -> function
        | Schema.Boolean_schema _ -> ()
        | Schema layer -> at file pointer (Schema.refusals layer));
  }

let lower placed =
  let file = Places.file placed.place in
  (file, placed.stamp lowering file "" placed.value)

let rec stamp_schema visit file pointer (schema : Schema.t) : Schema.t =
  visit.schema file pointer schema;
  match schema with
  | Boolean_schema _ -> schema
  | Schema layer ->
      let layer =
        Schema.map_at
          (fun tokens child ->
            stamp_schema visit file (List.fold_left ( / ) pointer tokens) child)
          layer
      in
      Schema
        {
          layer with
          ref_ = Option.map (visit.reference file (pointer / "$ref")) layer.ref_;
        }

(* A reference written at specs/src's top, until it is lowered. *)
let unwritten target = { Decode.target; file = ""; pointer = "" }

let id_of placed =
  match Places.id placed.place with
  | Some id -> id
  | None ->
      invalid_arg
        (Places.file placed.place ^ " is no JSON Schema, and has no $id")

(* JSON Schemas *)

let schema ?ref_ ?comment ?title ?description ?type_ ?format ?enum ?const
    ?default ?examples ?properties ?required ?additional_properties
    ?unevaluated_properties ?property_names ?min_properties ?max_properties
    ?items ?min_items ?max_items ?unique_items ?min_length ?max_length ?pattern
    ?minimum ?maximum ?all_of ?any_of ?one_of ?not_ ?discriminator ?defs ?codes
    ?type_parameters ?type_parameter ?sdk_error ?stream ?source ?held () :
    Schema.t =
  Schema
    {
      schema = None;
      id = None;
      ref_;
      comment;
      title;
      description;
      type_;
      format;
      enum;
      const;
      default;
      examples;
      properties;
      required;
      additional_properties;
      unevaluated_properties;
      property_names;
      min_properties;
      max_properties;
      items;
      min_items;
      max_items;
      unique_items;
      min_length;
      max_length;
      pattern;
      minimum;
      maximum;
      all_of;
      any_of;
      one_of;
      not_;
      discriminator;
      defs;
      codes;
      type_parameters;
      type_parameter;
      sdk_error;
      stream;
      source;
      held;
    }

let schema_at place : Schema.t -> Schema.t placed = function
  | Boolean_schema _ ->
      invalid_arg
        (Places.file place
       ^ " is a boolean schema, and a JSON Schema's file holds an object")
  | Schema layer ->
      {
        place;
        value = Schema { layer with schema = Some (); id = Places.id place };
        stamp = stamp_schema;
      }

let schema_file directory name = schema_at (Schema_file (directory, name))
let component = schema_file "components/schemas"
let table_schema area stem = schema_at (Table_schema (area, stem))
let ref placed = unwritten (id_of placed)

let ref_at placed pointer =
  match Schema.at_pointer pointer placed.value with
  | Some _ -> unwritten (id_of placed ^ "#" ^ pointer)
  | None ->
      invalid_arg
        (Printf.sprintf "%s holds no schema at %s" (Places.file placed.place)
           pointer)

let local pointer = unwritten ("#" ^ pointer)

let discriminator ?mapping property_name =
  {
    Schema.property_name;
    mapping =
      Option.map
        (List.map (fun (value, placed) -> (value, id_of placed)))
        mapping;
  }

(* OpenAPI *)

let stamp_or_ref stamp visit file pointer = function
  | Openapi.Ref reference ->
      Openapi.Ref (visit.reference file (pointer / "$ref") reference)
  | Inline value -> Inline (stamp visit file pointer value)

let stamp_media_type visit file pointer (media_type : Openapi.media_type) =
  {
    Openapi.schema =
      stamp_schema visit file (pointer / "schema") media_type.schema;
  }

let stamp_content visit file pointer =
  List.map (fun (name, media_type) ->
      (name, stamp_media_type visit file (pointer / "content" / name) media_type))

let stamp_parameter visit file pointer (parameter : Openapi.parameter) =
  {
    parameter with
    schema = stamp_schema visit file (pointer / "schema") parameter.schema;
  }

let stamp_response visit file pointer (response : Openapi.response) =
  {
    response with
    headers =
      Option.map
        (List.map (fun (name, (header : Openapi.header)) ->
             ( name,
               {
                 header with
                 schema =
                   stamp_schema visit file
                     (pointer / "headers" / name / "schema")
                     header.schema;
               } )))
        response.headers;
    content = Option.map (stamp_content visit file pointer) response.content;
  }

let stamp_operation visit file pointer (operation : Openapi.operation) =
  {
    operation with
    parameters =
      Option.map
        (List.mapi (fun i ->
             stamp_or_ref stamp_parameter visit file
               (pointer / "parameters" / string_of_int i)))
        operation.parameters;
    request_body =
      Option.map
        (fun (body : Openapi.request_body) ->
          {
            body with
            content =
              stamp_content visit file (pointer / "requestBody") body.content;
          })
        operation.request_body;
    responses =
      List.map
        (fun (code, response) ->
          ( code,
            stamp_or_ref stamp_response visit file
              (pointer / "responses" / code)
              response ))
        operation.responses;
  }

let stamp_path_item visit file pointer ({ get; put; post } : Openapi.path_item)
    =
  let operation verb =
    Option.map (stamp_operation visit file (pointer / verb))
  in
  {
    Openapi.get = operation "get" get;
    put = operation "put" put;
    post = operation "post" post;
  }

let stamp_document visit file pointer (document : Openapi.document) =
  let named at =
    List.map (fun (name, reference) ->
        (name, visit.reference file (at / name / "$ref") reference))
  in
  let components = pointer / "components" in
  {
    document with
    paths = named (pointer / "paths") document.paths;
    components =
      {
        document.components with
        parameters =
          Option.map
            (named (components / "parameters"))
            document.components.parameters;
        responses =
          Option.map
            (named (components / "responses"))
            document.components.responses;
        schemas = named (components / "schemas") document.components.schemas;
      };
  }

let document document value =
  { place = Document document; value; stamp = stamp_document }

let path_item document name value =
  { place = Path_item (document, name); value; stamp = stamp_path_item }

let parameter document name value =
  { place = Parameter (document, name); value; stamp = stamp_parameter }

let response document name value =
  { place = Response (document, name); value; stamp = stamp_response }

let file_ref placed =
  match placed.place with
  | Path_item _ | Parameter _ | Response _ ->
      unwritten (Places.file placed.place)
  | Schema_file _ | Table_schema _ ->
      invalid_arg
        (Places.file placed.place
       ^ " is a JSON Schema, which is named by its $id")
  | Document _ | Table _ | Case _ ->
      invalid_arg (Places.file placed.place ^ " is named by nothing")

(* Tables and corpus cases *)

let table area stem ~stamp value = { place = Table (area, stem); value; stamp }

let case directory name value =
  { place = Case (directory, name); value; stamp = (fun _ _ _ case -> case) }
