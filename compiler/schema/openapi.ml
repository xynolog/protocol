(* OpenAPI 3.1 as Protocol writes it: its two documents, their path items and
   their shared parameters and responses, with only the objects and members Protocol uses. *)

(* OpenAPI's Reference Object, in the places one stands for what it names: an
   object with "$ref" is a reference and nothing else. *)
type 'a or_ref = Ref of Decode.reference | Inline of 'a

(* x-xynolog-limits: named limits, each a count, "unlimited", or a group of
   limits by name. *)
type limit = Count of int | Unlimited | Limits of limits
and limits = (string * limit) list

type location = Path | Query | Header

type parameter = {
  name : string;
  in_ : location;
  required : bool;
  description : string option;
  schema : Schema.t;
}

type media_type = { schema : Schema.t }

(* A response's header. One not [required] is there when its [description] says
   it is. *)
type header = { description : string; required : bool; schema : Schema.t }

type response = {
  description : string;
  headers : (string * header) list option;
  content : (string * media_type) list option;
}

type request_body = { required : bool; content : (string * media_type) list }

(* A security requirement: the schemes it names, each with its scopes. *)
type security_requirement = (string * string list) list

type operation = {
  operation_id : string;
  summary : string;
  description : string;
  tags : string list option;
  security : security_requirement list;
  parameters : parameter or_ref list option;
  request_body : request_body option;
  responses : (string * response or_ref) list;
  limits : limits option;
}

type path_item = {
  get : operation option;
  put : operation option;
  post : operation option;
}

type license = { name : string; url : string }

type info = {
  title : string;
  version : string;
  description : string;
  license : license;
}

type server_variable = { default : string }

type server = {
  url : string;
  description : string;
  variables : (string * server_variable) list;
}

type security_scheme =
  | Http of {
      scheme : string;
      bearer_format : string;
      description : string option;
      limits : limits option;
    }
  | Api_key of { in_ : location; name : string; description : string }

type components = {
  security_schemes : (string * security_scheme) list;
  parameters : (string * Decode.reference) list option;
  responses : (string * Decode.reference) list option;
  schemas : (string * Decode.reference) list;
}

type document = {
  info : info;
  servers : server list;
  limits : limits;
  paths : (string * Decode.reference) list;
  components : components;
}

(* What Protocol refuses of an OpenAPI value that its type admits, each a
   refusal at a JSON Pointer under the value: a parameter or an operation
   named by an empty string, a path item with no operation, and a document
   with no server. *)
let under prefix =
  List.map (fun (pointer, message) -> (prefix ^ pointer, message))

let parameter_refusals (parameter : parameter) =
  Decode.empty_string "/name" parameter.name

let operation_refusals (operation : operation) =
  Decode.empty_string "/operationId" operation.operation_id
  @
  match operation.parameters with
  | None -> []
  | Some parameters ->
      List.concat
        (List.mapi
           (fun index -> function
             | Inline parameter ->
                 under
                   (Printf.sprintf "/parameters/%d" index)
                   (parameter_refusals parameter)
             | Ref _ -> [])
           parameters)

let path_item_refusals ({ get; put; post } : path_item) =
  (match (get, put, post) with
    | None, None, None -> [ ("", "a path item with no operation") ]
    | _ -> [])
  @ List.concat_map
      (fun (method_, operation) ->
        Option.fold ~none:[]
          ~some:(fun operation ->
            under ("/" ^ method_) (operation_refusals operation))
          operation)
      [ ("get", get); ("put", put); ("post", post) ]

let document_refusals (document : document) =
  Decode.empty_list "/servers" document.servers

(* Each object as Protocol writes it: every member it states, in the order
   its decoder reads them. *)

open struct
  let some name f = Option.map (fun v -> (name, f v))
  let string v = `String v
  let fields members : Yojson.Safe.t = `Assoc (List.filter_map Fun.id members)

  let named f pairs : Yojson.Safe.t =
    `Assoc (List.map (fun (k, v) -> (k, f v)) pairs)

  let location_word = function
    | Path -> "path"
    | Query -> "query"
    | Header -> "header"
end

let encode_reference (r : Decode.reference) : Yojson.Safe.t =
  `Assoc [ ("$ref", string r.target) ]

let encode_or_ref f = function
  | Ref reference -> encode_reference reference
  | Inline value -> f value

let rec encode_limit = function
  | Count n -> `Int n
  | Unlimited -> string "unlimited"
  | Limits limits -> encode_limits limits

and encode_limits limits = named encode_limit limits

let encode_parameter ({ name; in_; required; description; schema } : parameter)
    =
  fields
    [
      Some ("name", string name);
      Some ("in", string (location_word in_));
      Some ("required", `Bool required);
      some "description" string description;
      Some ("schema", Schema.encode schema);
    ]

let encode_media_type ({ schema } : media_type) =
  fields [ Some ("schema", Schema.encode schema) ]

let encode_header ({ description; required; schema } : header) =
  fields
    [
      Some ("description", string description);
      Some ("required", `Bool required);
      Some ("schema", Schema.encode schema);
    ]

let encode_response ({ description; headers; content } : response) =
  fields
    [
      Some ("description", string description);
      some "headers" (named encode_header) headers;
      some "content" (named encode_media_type) content;
    ]

let encode_request_body ({ required; content } : request_body) =
  fields
    [
      Some ("required", `Bool required);
      Some ("content", named encode_media_type content);
    ]

let encode_operation (o : operation) =
  fields
    [
      Some ("operationId", string o.operation_id);
      Some ("summary", string o.summary);
      Some ("description", string o.description);
      some "tags" (fun tags -> `List (List.map string tags)) o.tags;
      Some
        ( "security",
          `List
            (List.map
               (named (fun scopes -> `List (List.map string scopes)))
               o.security) );
      some "parameters"
        (fun ps -> `List (List.map (encode_or_ref encode_parameter) ps))
        o.parameters;
      some "requestBody" encode_request_body o.request_body;
      Some ("responses", named (encode_or_ref encode_response) o.responses);
      some "x-xynolog-limits" encode_limits o.limits;
    ]

let encode_path_item ({ get; put; post } : path_item) =
  fields
    [
      some "get" encode_operation get;
      some "put" encode_operation put;
      some "post" encode_operation post;
    ]

let encode_security_scheme = function
  | Http { scheme; bearer_format; description; limits } ->
      fields
        [
          Some ("type", string "http");
          Some ("scheme", string scheme);
          Some ("bearerFormat", string bearer_format);
          some "description" string description;
          some "x-xynolog-limits" encode_limits limits;
        ]
  | Api_key { in_; name; description } ->
      fields
        [
          Some ("type", string "apiKey");
          Some ("in", string (location_word in_));
          Some ("name", string name);
          Some ("description", string description);
        ]

let encode_components (c : components) =
  fields
    [
      Some ("securitySchemes", named encode_security_scheme c.security_schemes);
      some "parameters" (named encode_reference) c.parameters;
      some "responses" (named encode_reference) c.responses;
      Some ("schemas", named encode_reference c.schemas);
    ]

let encode_document (d : document) =
  let { title; version; description; license = { name; url } } = d.info in
  fields
    [
      Some ("openapi", string "3.1.1");
      Some
        ( "info",
          fields
            [
              Some ("title", string title);
              Some ("version", string version);
              Some ("description", string description);
              Some
                ( "license",
                  fields
                    [ Some ("name", string name); Some ("url", string url) ] );
            ] );
      Some
        ( "servers",
          `List
            (List.map
               (fun ({ url; description; variables } : server) ->
                 fields
                   [
                     Some ("url", string url);
                     Some ("description", string description);
                     Some
                       ( "variables",
                         named
                           (fun ({ default } : server_variable) ->
                             fields [ Some ("default", string default) ])
                           variables );
                   ])
               d.servers) );
      Some ("x-xynolog-limits", encode_limits d.limits);
      Some ("paths", named encode_reference d.paths);
      Some ("components", encode_components d.components);
    ]
