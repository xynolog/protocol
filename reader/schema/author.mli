(** Protocol written as OCaml values: each JSON Schema, OpenAPI file, table and
    corpus case, placed by its kind, its area and its name ([Places.place]), and
    lowered to what the reader reads of its file. A reference is written to the
    value it names, not to its file's name, so what it names is there. *)

type visit = {
  reference : string -> string -> Decode.reference -> Decode.reference;
      (** [reference file pointer reference]: the reference written in [file] at
          [pointer]. *)
  schema : string -> string -> Schema.t -> unit;
      (** Given each JSON Schema, every one a value holds, its own and those it
          holds, with the file and the pointer it is at. *)
}
(** What a stamp does at each reference and each JSON Schema a value holds,
    walking it as its file holds it. *)

type 'a placed
(** A value, and the place its file is at. *)

val place : 'a placed -> Places.place

val lower : 'a placed -> string * 'a
(** Its file, and the value as the reader reads it there: each reference it
    holds written in that file, at its place in it. *)

(** {1 JSON Schemas} *)

val schema :
  ?ref_:Decode.reference ->
  ?comment:string ->
  ?title:string ->
  ?description:string ->
  ?type_:Schema.type_name list ->
  ?format:Schema.format ->
  ?enum:Schema.literal list ->
  ?const:Schema.literal ->
  ?default:Schema.literal ->
  ?examples:Yojson.Safe.t list ->
  ?properties:(string * Schema.t) list ->
  ?required:string list ->
  ?additional_properties:Schema.t ->
  ?unevaluated_properties:Schema.t ->
  ?property_names:Schema.t ->
  ?min_properties:int ->
  ?max_properties:int ->
  ?items:Schema.t ->
  ?min_items:int ->
  ?max_items:int ->
  ?unique_items:bool ->
  ?min_length:int ->
  ?max_length:int ->
  ?pattern:string ->
  ?minimum:float ->
  ?maximum:float ->
  ?all_of:Schema.t list ->
  ?any_of:Schema.t list ->
  ?one_of:Schema.t list ->
  ?not_:Schema.t ->
  ?discriminator:Schema.discriminator ->
  ?defs:(string * Schema.t) list ->
  ?codes:string list ->
  ?type_parameters:string list ->
  ?type_parameter:string ->
  ?sdk_error:unit ->
  ?stream:unit ->
  ?source:unit ->
  ?held:unit ->
  unit ->
  Schema.t
(** A schema that states what it is given. Its [$schema] and [$id] are its
    place's, which a placed schema states. *)

val schema_file : string -> string -> Schema.t -> Schema.t placed
(** [schema_file directory name schema]: a JSON Schema of its own, in
    [directory] (["" ] at specs/src's top), its [$id] [name]'s. *)

val component : string -> Schema.t -> Schema.t placed
(** A component of the gateway's document, in components/schemas. *)

val table_schema : string -> string -> Schema.t -> Schema.t placed
(** [table_schema area stem schema]: the JSON Schema of the table [stem] of
    [area]. *)

val ref : Schema.t placed -> Decode.reference
(** A reference to a JSON Schema, by its [$id]. *)

val ref_at : Schema.t placed -> string -> Decode.reference
(** A reference to the schema at a JSON Pointer within a JSON Schema. Refused
    where the pointer names no schema it holds. *)

val local : string -> Decode.reference
(** A reference to the schema at a JSON Pointer within the schema's own file. *)

val discriminator :
  ?mapping:(string * Schema.t placed) list -> string -> Schema.discriminator
(** A discriminator by its property's name, mapping each of its values to a JSON
    Schema. *)

(** {1 OpenAPI} *)

val document : Places.document -> Openapi.document -> Openapi.document placed

val path_item :
  Places.document -> string -> Openapi.path_item -> Openapi.path_item placed

val parameter :
  Places.document -> string -> Openapi.parameter -> Openapi.parameter placed

val response :
  Places.document -> string -> Openapi.response -> Openapi.response placed

val file_ref : 'a placed -> Decode.reference
(** A reference to a path item, a parameter or a response, by its file. Refused
    for a JSON Schema, which is named by its [$id], and for a document, a table
    or a corpus case, which nothing names. *)

(** {1 Tables and corpus cases} *)

val table :
  string ->
  string ->
  stamp:(visit -> string -> string -> 'a -> 'a) ->
  'a ->
  'a placed
(** [table area stem ~stamp rows]: the table [stem] of [area].
    [stamp visit file pointer] walks its rows as [file] holds them, under
    [pointer]: its model's [stamp]. *)

val case : Places.layer -> string -> 'a -> 'a placed
(** [case layer name case]: a case of the corpus, in the directory of its layer
    ([Places.layer_directory]). *)

(** {1 Writing references} *)

val lowering : visit
(** Each reference written in its file, naming what it names, as [lower] writes
    it. *)

val checking : (Decode.error -> unit) -> visit
(** [checking found]: the visit that gives [found] what Protocol refuses of each
    JSON Schema and each reference a value holds and their decoders admit, each
    where it is written: of a schema's own keywords, [Schema.refusals]; of a
    reference, an empty target, which names nothing. It leaves each reference as
    it is. *)

val stamp_schema : visit -> string -> string -> Schema.t -> Schema.t
(** [stamp_schema visit file pointer schema]: [schema], walked as [file] holds
    it at [pointer]. *)

val stamp_document :
  visit -> string -> string -> Openapi.document -> Openapi.document

val stamp_path_item :
  visit -> string -> string -> Openapi.path_item -> Openapi.path_item

val stamp_parameter :
  visit -> string -> string -> Openapi.parameter -> Openapi.parameter

val stamp_response :
  visit -> string -> string -> Openapi.response -> Openapi.response
