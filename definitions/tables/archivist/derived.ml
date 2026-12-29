open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_derived

let is = Layout.is
let view = "resources/{shard}/{resourceId}.json"
let entity_types = "projections/entitytypes.json"
let tag_schemas = "projections/tagschemas.json"
let profiles = "projections/profiles.json"
let storage_uri = "projections/storage-uri/{shard}/{uriHash}.json"

(* What fills a part of a path here as it does in the layout's. *)
let as_in_the_layout (hole : Xynolog_protocol.Tables.Archivist_layout.path_hole)
    =
  { name = hole.name; what = hole.what; schema = hole.schema }

let v =
  Author.table "archivist" "derived" ~stamp
    {
      comment =
        "What the Archivist makes of the record, in its state directory \
         (ARCHIVIST.md § The views): it can make every file here again from \
         what is in the knowledge base's folder, and none of them is part of a \
         knowledge base. `files` is each kind, and `holes` says what fills \
         each part of a path that is in braces: `{shard}`, `{resourceId}` and \
         `{uriHash}`. Each file is JSON indented by two spaces. One of the \
         vocabulary's or the principals' that is absent reads as empty.";
      files =
        {
          view =
            {
              what =
                "A resource's view: its descriptor and its annotations, as the \
                 events of its stream leave them.";
              path = view;
              sharded_by = Some Resource_id;
              schema = is Definitions_schemas.Resource_view.v;
            };
          entity_types =
            {
              what = "Every entity type of the vocabulary.";
              path = entity_types;
              sharded_by = None;
              schema = is Definitions_schemas.Entity_types_projection.v;
            };
          tag_schemas =
            {
              what = "Every tag schema of the vocabulary.";
              path = tag_schemas;
              sharded_by = None;
              schema = is Definitions_schemas.Tag_schemas_projection.v;
            };
          profiles =
            {
              what = "What each principal is called, and since when.";
              path = profiles;
              sharded_by = None;
              schema = is Definitions_schemas.Profiles_projection.v;
            };
          storage_uri =
            {
              what =
                "An entry of the storage-uri index: which resource holds the \
                 file at a storage URI, as its display or as another of its \
                 representations.";
              path = storage_uri;
              sharded_by = Some Uri;
              schema = is Definitions_schemas.Storage_uri_entry.v;
            };
        };
      holes =
        [
          as_in_the_layout Layout.shard;
          as_in_the_layout Layout.resource_id;
          {
            name = "uriHash";
            what =
              "The SHA-256 of the UTF-8 bytes of the entry's `uri`, in \
               lowercase hex.";
            schema = Layout.sha256;
          };
        ];
    }
