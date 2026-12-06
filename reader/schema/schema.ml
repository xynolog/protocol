(* A JSON Schema as Protocol writes them: JSON Schema 2020-12, OpenAPI 3.1's
   dialect, and only the keywords, types and formats Protocol uses. A keyword outside that set is
   refused, so a spec that starts using one stops the run until the model
   knows it. What the decoder admits of a keyword and Protocol does not,
   which a schema written in OCaml can hold too, [refusals] refuses. *)

type type_name = String | Object | Integer | Array | Boolean | Number | Null
type format = Date_time | Uri | Binary

type literal =
  | String_literal of string
  | Int_literal of int
  | Bool_literal of bool

type discriminator = {
  property_name : string;
  mapping : (string * string) list option;
}

(* One schema's keywords, with ['a] wherever a keyword holds schemas: a
   schema is a layer whose children are schemas, and [map] rewrites a layer's
   children with nothing else of it changed. *)
type 'a layer = {
  schema : unit option;
      (** [$schema], which states JSON Schema 2020-12 ([Decode.dialect]) and
          nothing else. *)
  id : string option;
  ref_ : Decode.reference option;
  comment : string option;
  title : string option;
  description : string option;
  type_ : type_name list option;
  format : format option;
  enum : literal list option;
  const : literal option;
  default : literal option;
  examples : Yojson.Safe.t list option;
  properties : (string * 'a) list option;
  required : string list option;
  additional_properties : 'a option;
  unevaluated_properties : 'a option;
  property_names : 'a option;
  min_properties : int option;
  max_properties : int option;
  items : 'a option;
  min_items : int option;
  max_items : int option;
  unique_items : bool option;
  min_length : int option;
  max_length : int option;
  pattern : string option;
  minimum : float option;
  maximum : float option;
  all_of : 'a list option;
  any_of : 'a list option;
  one_of : 'a list option;
  not_ : 'a option;
  discriminator : discriminator option;
  defs : (string * 'a) list option;
  codes : string list option;
      (** [x-xynolog-codes]: a string that is a code of one of the vocabularies
          of errors/codes.json it names, a non-empty list. *)
  type_parameters : string list option;
      (** [x-xynolog-typeParameters]: the types a client type is generic over,
          which a reference to it gives as its [typeArguments]. *)
  type_parameter : string option;
      (** [x-xynolog-typeParameter]: a value of one of the types its client type
          is generic over, by its name. *)
  sdk_error : unit option;
      (** [x-xynolog-sdkError]: the SDK's own error, which each SDK states in
          its own language and no schema states. *)
  stream : unit option;
      (** [x-xynolog-stream]: bytes read once, in order, as they arrive: each
          SDK's own read-once stream, never held whole. *)
  source : unit option;
      (** [x-xynolog-source]: bytes opened afresh each time they are to be sent,
          each opening read once from the first byte: each SDK's own source of
          bytes, never kept whole in memory. *)
  held : unit option;
      (** [x-xynolog-held]: a source of bytes that every SDK takes held by the
          host as well, as a handle, such as a file: sent by the host's own
          network stack, unread by the SDK, where that stack sends one. *)
}

type t = Boolean_schema of bool | Schema of schema
and schema = t layer

(* A schema that states nothing. *)
let empty : schema =
  {
    schema = None;
    id = None;
    ref_ = None;
    comment = None;
    title = None;
    description = None;
    type_ = None;
    format = None;
    enum = None;
    const = None;
    default = None;
    examples = None;
    properties = None;
    required = None;
    additional_properties = None;
    unevaluated_properties = None;
    property_names = None;
    min_properties = None;
    max_properties = None;
    items = None;
    min_items = None;
    max_items = None;
    unique_items = None;
    min_length = None;
    max_length = None;
    pattern = None;
    minimum = None;
    maximum = None;
    all_of = None;
    any_of = None;
    one_of = None;
    not_ = None;
    discriminator = None;
    defs = None;
    codes = None;
    type_parameters = None;
    type_parameter = None;
    sdk_error = None;
    stream = None;
    source = None;
    held = None;
  }

(* [layer] with [f] applied to each schema it holds, in the order its
   keywords are written here, given the tokens of its place under [layer]:
   ["properties"; name], ["items"], ["allOf"; index] and so on, as JSON
   Pointer tokens, unescaped. A [$ref] holds none: it names a schema, and what
   that is is the reader's to resolve. The pattern names every field, so a
   keyword the model learns is one this must place. *)
let map_at f
    {
      schema;
      id;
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
    } =
  let one keyword = Option.map (f [ keyword ]) in
  let each keyword =
    Option.map (List.mapi (fun i s -> f [ keyword; string_of_int i ] s))
  in
  let named keyword =
    Option.map (List.map (fun (name, s) -> (name, f [ keyword; name ] s)))
  in
  let properties = named "properties" properties in
  let additional_properties =
    one "additionalProperties" additional_properties
  in
  let unevaluated_properties =
    one "unevaluatedProperties" unevaluated_properties
  in
  let property_names = one "propertyNames" property_names in
  let items = one "items" items in
  let all_of = each "allOf" all_of in
  let any_of = each "anyOf" any_of in
  let one_of = each "oneOf" one_of in
  let not_ = one "not" not_ in
  let defs = named "$defs" defs in
  {
    schema;
    id;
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

(* [layer] with [f] applied to each schema it holds, in [map_at]'s order. *)
let map f layer = map_at (fun _ -> f) layer

(* The schemas [layer] holds, each with the tokens of its place under it, in
   [map_at]'s order. *)
let placed_children layer =
  let found = ref [] in
  ignore (map_at (fun tokens s -> found := (tokens, s) :: !found) layer);
  List.rev !found

(* The schemas [layer] holds, in [map_at]'s order. *)
let children layer = List.map snd (placed_children layer)

(* [map], for an [f] that may refuse: the layer of its results, or its first
   refusal in [children]'s order. *)
let traverse f layer =
  let ( let* ) = Result.bind in
  let one = function
    | None -> Ok None
    | Some s -> Result.map Option.some (f s)
  in
  let list g xs =
    Result.map List.rev
      (List.fold_left
         (fun found x ->
           let* found = found in
           let* y = g x in
           Ok (y :: found))
         (Ok []) xs)
  in
  let each = function
    | None -> Ok None
    | Some xs -> Result.map Option.some (list f xs)
  in
  let named = function
    | None -> Ok None
    | Some ps ->
        Result.map Option.some
          (list
             (fun (name, s) ->
               let* s = f s in
               Ok (name, s))
             ps)
  in
  let* properties = named layer.properties in
  let* additional_properties = one layer.additional_properties in
  let* unevaluated_properties = one layer.unevaluated_properties in
  let* property_names = one layer.property_names in
  let* items = one layer.items in
  let* all_of = each layer.all_of in
  let* any_of = each layer.any_of in
  let* one_of = each layer.one_of in
  let* not_ = one layer.not_ in
  let* defs = named layer.defs in
  Ok
    {
      layer with
      properties;
      additional_properties;
      unevaluated_properties;
      property_names;
      items;
      all_of;
      any_of;
      one_of;
      not_;
      defs;
    }

(* The one recursion over a schema: each schema it holds is folded first, in
   [children]'s order, and [schema] is given the layer of their results. It
   stops at a [$ref]: a walk that follows one is given what resolves it, and
   folds the schema it names itself. *)
let rec cata ~boolean ~schema = function
  | Boolean_schema b -> boolean b
  | Schema layer -> schema (map (cata ~boolean ~schema) layer)

(* [cata], with each schema held beside its result: for a walk that reads
   what a child states as well as what the walk made of it. A walk whose
   result is a function of its context (a file, a pointer, a trail) calls
   only the children it means to, in its own order. *)
let rec para ~boolean ~schema = function
  | Boolean_schema b -> boolean b
  | Schema layer ->
      schema (map (fun child -> (child, para ~boolean ~schema child)) layer)

(* The schema at [pointer] in [s]: a JSON Pointer through the schemas [s]
   holds, as [map_at] places them; none where it names no schema [s] holds. *)
let at_pointer pointer s =
  let rec strip place tokens =
    match (place, tokens) with
    | [], rest -> Some rest
    | p :: place, t :: tokens when p = t -> strip place tokens
    | _ -> None
  in
  let rec at tokens s =
    match (tokens, s) with
    | [], s -> Some s
    | _, Boolean_schema _ -> None
    | tokens, Schema layer ->
        List.find_map
          (fun (place, child) ->
            Option.bind (strip place tokens) (fun rest -> at rest child))
          (placed_children layer)
  in
  match String.split_on_char '/' pointer with
  | [ "" ] -> Some s
  | "" :: tokens -> at (List.map Decode.unescape tokens) s
  | _ -> None

(* The keywords [schema] states, by their names in the spec. The pattern
   names every field, so a keyword the model learns is one this must name. *)
let keywords
    {
      schema;
      id;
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
    } =
  let is name value = if Option.is_some value then [ name ] else [] in
  List.concat
    [
      is "$schema" schema;
      is "$id" id;
      is "$ref" ref_;
      is "$comment" comment;
      is "title" title;
      is "description" description;
      is "type" type_;
      is "format" format;
      is "enum" enum;
      is "const" const;
      is "default" default;
      is "examples" examples;
      is "properties" properties;
      is "required" required;
      is "additionalProperties" additional_properties;
      is "unevaluatedProperties" unevaluated_properties;
      is "propertyNames" property_names;
      is "minProperties" min_properties;
      is "maxProperties" max_properties;
      is "items" items;
      is "minItems" min_items;
      is "maxItems" max_items;
      is "uniqueItems" unique_items;
      is "minLength" min_length;
      is "maxLength" max_length;
      is "pattern" pattern;
      is "minimum" minimum;
      is "maximum" maximum;
      is "allOf" all_of;
      is "anyOf" any_of;
      is "oneOf" one_of;
      is "not" not_;
      is "discriminator" discriminator;
      is "$defs" defs;
      is "x-xynolog-codes" codes;
      is "x-xynolog-typeParameters" type_parameters;
      is "x-xynolog-typeParameter" type_parameter;
      is "x-xynolog-sdkError" sdk_error;
      is "x-xynolog-stream" stream;
      is "x-xynolog-source" source;
      is "x-xynolog-held" held;
    ]

let literal_json : literal -> Yojson.Safe.t = function
  | String_literal s -> `String s
  | Int_literal n -> `Int n
  | Bool_literal b -> `Bool b

let type_word : type_name -> string = function
  | String -> "string"
  | Object -> "object"
  | Integer -> "integer"
  | Array -> "array"
  | Boolean -> "boolean"
  | Number -> "number"
  | Null -> "null"

let format_word : format -> string = function
  | Date_time -> "date-time"
  | Uri -> "uri"
  | Binary -> "binary"

(* A schema as an SDK's validator reads it at run time: every keyword but
   those that only describe it. *)
let runtime : t -> Yojson.Safe.t =
  cata
    ~boolean:(fun b -> `Bool b)
    ~schema:(fun s ->
      let some name f = Option.map (fun v -> (name, f v)) in
      let int n = `Int n in
      let schemas = Option.map (fun xs -> `List xs) in
      `Assoc
        (List.filter_map Fun.id
           [
             some "$ref" (fun (r : Decode.reference) -> `String r.target) s.ref_;
             some "type"
               (function
                 | [ t ] -> `String (type_word t)
                 | ts -> `List (List.map (fun t -> `String (type_word t)) ts))
               s.type_;
             some "format" (fun f -> `String (format_word f)) s.format;
             some "enum" (fun vs -> `List (List.map literal_json vs)) s.enum;
             some "const" literal_json s.const;
             some "properties" (fun ps -> `Assoc ps) s.properties;
             some "required"
               (fun rs -> `List (List.map (fun r -> `String r) rs))
               s.required;
             some "additionalProperties" Fun.id s.additional_properties;
             some "unevaluatedProperties" Fun.id s.unevaluated_properties;
             some "propertyNames" Fun.id s.property_names;
             some "minProperties" int s.min_properties;
             some "maxProperties" int s.max_properties;
             some "items" Fun.id s.items;
             some "minItems" int s.min_items;
             some "maxItems" int s.max_items;
             some "uniqueItems" (fun b -> `Bool b) s.unique_items;
             some "minLength" int s.min_length;
             some "maxLength" int s.max_length;
             some "pattern" (fun p -> `String p) s.pattern;
             some "minimum" (fun f -> `Float f) s.minimum;
             some "maximum" (fun f -> `Float f) s.maximum;
             Option.map (fun v -> ("allOf", v)) (schemas s.all_of);
             Option.map (fun v -> ("anyOf", v)) (schemas s.any_of);
             Option.map (fun v -> ("oneOf", v)) (schemas s.one_of);
             some "not" Fun.id s.not_;
             some "$defs" (fun ds -> `Assoc ds) s.defs;
           ]))

(* A schema as Protocol writes it: every keyword it states, in the order the
   model holds them. *)
let encode : t -> Yojson.Safe.t =
  cata
    ~boolean:(fun b -> `Bool b)
    ~schema:(fun s ->
      let some name f = Option.map (fun v -> (name, f v)) in
      let int n = `Int n and string v = `String v and stated () = `Bool true in
      let strings vs = `List (List.map string vs) in
      `Assoc
        (List.filter_map Fun.id
           [
             some "$schema" (fun () -> string Decode.dialect) s.schema;
             some "$id" string s.id;
             some "$ref" (fun (r : Decode.reference) -> string r.target) s.ref_;
             some "$comment" string s.comment;
             some "title" string s.title;
             some "description" string s.description;
             some "type"
               (function
                 | [ t ] -> string (type_word t)
                 | ts -> `List (List.map (fun t -> string (type_word t)) ts))
               s.type_;
             some "format" (fun f -> string (format_word f)) s.format;
             some "enum" (fun vs -> `List (List.map literal_json vs)) s.enum;
             some "const" literal_json s.const;
             some "default" literal_json s.default;
             some "examples" (fun vs -> `List vs) s.examples;
             some "properties" (fun ps -> `Assoc ps) s.properties;
             some "required" strings s.required;
             some "additionalProperties" Fun.id s.additional_properties;
             some "unevaluatedProperties" Fun.id s.unevaluated_properties;
             some "propertyNames" Fun.id s.property_names;
             some "minProperties" int s.min_properties;
             some "maxProperties" int s.max_properties;
             some "items" Fun.id s.items;
             some "minItems" int s.min_items;
             some "maxItems" int s.max_items;
             some "uniqueItems" (fun b -> `Bool b) s.unique_items;
             some "minLength" int s.min_length;
             some "maxLength" int s.max_length;
             some "pattern" string s.pattern;
             some "minimum" (fun f -> `Float f) s.minimum;
             some "maximum" (fun f -> `Float f) s.maximum;
             some "allOf" (fun vs -> `List vs) s.all_of;
             some "anyOf" (fun vs -> `List vs) s.any_of;
             some "oneOf" (fun vs -> `List vs) s.one_of;
             some "not" Fun.id s.not_;
             some "discriminator"
               (fun { property_name; mapping } ->
                 `Assoc
                   (("propertyName", string property_name)
                   :: Option.to_list
                        (Option.map
                           (fun pairs ->
                             ( "mapping",
                               `Assoc
                                 (List.map (fun (k, v) -> (k, string v)) pairs)
                             ))
                           mapping)))
               s.discriminator;
             some "$defs" (fun ds -> `Assoc ds) s.defs;
             some "x-xynolog-codes" strings s.codes;
             some "x-xynolog-typeParameters" strings s.type_parameters;
             some "x-xynolog-typeParameter" string s.type_parameter;
             some "x-xynolog-sdkError" stated s.sdk_error;
             some "x-xynolog-stream" stated s.stream;
             some "x-xynolog-source" stated s.source;
             some "x-xynolog-held" stated s.held;
           ]))

let type_name =
  Decode.enum
    [
      ("string", String);
      ("object", Object);
      ("integer", Integer);
      ("array", Array);
      ("boolean", Boolean);
      ("number", Number);
      ("null", Null);
    ]

let types cursor =
  match Decode.kind cursor with
  | Decode.Array -> Decode.list type_name cursor
  | _ -> [ type_name cursor ]

let format =
  Decode.enum [ ("date-time", Date_time); ("uri", Uri); ("binary", Binary) ]

let literal cursor =
  match Decode.kind cursor with
  | Decode.String -> String_literal (Decode.string cursor)
  | Decode.Int -> Int_literal (Decode.int cursor)
  | Decode.Bool -> Bool_literal (Decode.bool cursor)
  | _ -> Decode.refuse cursor "expected a string, integer or boolean literal"

let discriminator =
  Decode.obj (fun o ->
      let property_name = Decode.required o "propertyName" Decode.string in
      let mapping = Decode.optional o "mapping" (Decode.map Decode.string) in
      { property_name; mapping })

let of_types types literal =
  match literal with
  | String_literal _ -> List.mem String types
  | Int_literal _ -> List.mem Integer types || List.mem Number types
  | Bool_literal _ -> List.mem Boolean types

(* What Protocol refuses of a schema's own keywords that their decoder
   admits, each a refusal at a JSON Pointer under the schema; the schemas
   [layer] holds are refused as their own. Its [enum] and [const] are of the
   [type] it states, and only an [array] has [items], only an [object]
   [properties] (Redocly's no-enum-type-mismatch and no-schema-type-mismatch)
   and only a [string] codes, a stream or a source. A list that names
   something names one or more, and no name is empty. A stream or a source is
   of bytes, a source is no stream, and only a source is held. An SDK reads
   its [pattern] ([Pattern]). *)
let refusals layer =
  let only owner keyword =
    match layer.type_ with
    | Some [ single ] when single <> owner ->
        [
          ( "/" ^ keyword,
            Printf.sprintf "%s under type %s: only %s has %s" keyword
              (type_word single) (type_word owner) keyword );
        ]
    | _ -> []
  in
  let admitted keyword literals =
    match layer.type_ with
    | Some (_ :: _ as types) ->
        List.filter_map
          (fun literal ->
            if of_types types literal then None
            else
              Some
                ( "/" ^ keyword,
                  Printf.sprintf "holds %s, which is none of %s"
                    (Yojson.Safe.to_string (literal_json literal))
                    (String.concat ", " (List.map type_word types)) ))
          literals
    | Some [] | None -> []
  in
  let names keyword names =
    Decode.empty_list ("/" ^ keyword) names
    @ List.concat
        (List.mapi
           (fun index name ->
             Decode.empty_string (Printf.sprintf "/%s/%d" keyword index) name)
           names)
  in
  let of_bytes keyword what =
    if layer.format = Some Binary then []
    else
      [
        ( "/" ^ keyword,
          Printf.sprintf "%s without format binary: only bytes are a %s" keyword
            what );
      ]
  in
  let given refusals = Option.fold ~none:[] ~some:refusals in
  given (Decode.empty_string "/$id") layer.id
  @ given (Decode.empty_list "/type") layer.type_
  @ given
      (fun literals ->
        Decode.empty_list "/enum" literals @ admitted "enum" literals)
      layer.enum
  @ given (fun literal -> admitted "const" [ literal ]) layer.const
  @ given (Decode.empty_list "/examples") layer.examples
  @ given (fun _ -> only Object "properties") layer.properties
  @ given (fun _ -> only Array "items") layer.items
  @ given
      (fun pattern ->
        Option.to_list
          (Option.map
             (fun why -> ("/pattern", "the pattern " ^ why))
             (Pattern.refusal pattern)))
      layer.pattern
  @ given (Decode.empty_list "/allOf") layer.all_of
  @ given (Decode.empty_list "/anyOf") layer.any_of
  @ given (Decode.empty_list "/oneOf") layer.one_of
  @ given
      (fun codes ->
        match only String "x-xynolog-codes" with
        | [] -> names "x-xynolog-codes" codes
        | refused -> refused)
      layer.codes
  @ given (names "x-xynolog-typeParameters") layer.type_parameters
  @ given (Decode.empty_string "/x-xynolog-typeParameter") layer.type_parameter
  @ given
      (fun () ->
        match only String "x-xynolog-stream" with
        | [] -> of_bytes "x-xynolog-stream" "stream"
        | refused -> refused)
      layer.stream
  @ given
      (fun () ->
        match only String "x-xynolog-source" with
        | [] -> (
            match (of_bytes "x-xynolog-source" "source", layer.stream) with
            | [], Some () ->
                [
                  ( "/x-xynolog-source",
                    "x-xynolog-source beside x-xynolog-stream: bytes opened \
                     afresh are not bytes read once" );
                ]
            | refused, _ -> refused)
        | refused -> refused)
      layer.source
  @
  match (layer.held, layer.source) with
  | Some (), None ->
      [
        ( "/x-xynolog-held",
          "x-xynolog-held without x-xynolog-source: only a source of bytes is \
           held by its host" );
      ]
  | _ -> []

(* A keyword that states true or is left out. *)
let stated keyword cursor =
  if not (Decode.bool cursor) then
    Decode.refuse cursor (keyword ^ " states true or is left out")

let rec decode cursor =
  match Decode.kind cursor with
  | Decode.Bool -> Boolean_schema (Decode.bool cursor)
  | _ -> Schema (schema cursor)

and schema cursor =
  Decode.obj
    (fun o ->
      let schema =
        Decode.optional o "$schema" (Decode.literal Decode.dialect)
      in
      let id = Decode.optional o "$id" Decode.string in
      let ref_ = Decode.optional o "$ref" Decode.reference in
      let comment = Decode.optional o "$comment" Decode.string in
      let title = Decode.optional o "title" Decode.string in
      let description = Decode.optional o "description" Decode.string in
      let type_ = Decode.optional o "type" types in
      let format = Decode.optional o "format" format in
      let enum = Decode.optional o "enum" (Decode.list literal) in
      let const = Decode.optional o "const" literal in
      let default = Decode.optional o "default" literal in
      let examples = Decode.optional o "examples" (Decode.list Decode.json) in
      let properties = Decode.optional o "properties" (Decode.map decode) in
      let required = Decode.optional o "required" (Decode.list Decode.string) in
      let additional_properties =
        Decode.optional o "additionalProperties" decode
      in
      let unevaluated_properties =
        Decode.optional o "unevaluatedProperties" decode
      in
      let property_names = Decode.optional o "propertyNames" decode in
      let min_properties = Decode.optional o "minProperties" Decode.int in
      let max_properties = Decode.optional o "maxProperties" Decode.int in
      let items = Decode.optional o "items" decode in
      let min_items = Decode.optional o "minItems" Decode.int in
      let max_items = Decode.optional o "maxItems" Decode.int in
      let unique_items = Decode.optional o "uniqueItems" Decode.bool in
      let min_length = Decode.optional o "minLength" Decode.int in
      let max_length = Decode.optional o "maxLength" Decode.int in
      let pattern = Decode.optional o "pattern" Decode.string in
      let minimum = Decode.optional o "minimum" Decode.number in
      let maximum = Decode.optional o "maximum" Decode.number in
      let all_of = Decode.optional o "allOf" (Decode.list decode) in
      let any_of = Decode.optional o "anyOf" (Decode.list decode) in
      let one_of = Decode.optional o "oneOf" (Decode.list decode) in
      let not_ = Decode.optional o "not" decode in
      let discriminator = Decode.optional o "discriminator" discriminator in
      let defs = Decode.optional o "$defs" (Decode.map decode) in
      let codes =
        Decode.optional o "x-xynolog-codes" (Decode.list Decode.string)
      in
      let type_parameters =
        Decode.optional o "x-xynolog-typeParameters" (Decode.list Decode.string)
      in
      let type_parameter =
        Decode.optional o "x-xynolog-typeParameter" Decode.string
      in
      let sdk_error =
        Decode.optional o "x-xynolog-sdkError" (stated "x-xynolog-sdkError")
      in
      let stream =
        Decode.optional o "x-xynolog-stream" (stated "x-xynolog-stream")
      in
      let source =
        Decode.optional o "x-xynolog-source" (stated "x-xynolog-source")
      in
      let held = Decode.optional o "x-xynolog-held" (stated "x-xynolog-held") in
      {
        schema;
        id;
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
      })
    cursor
