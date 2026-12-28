open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_layout

(* What a knowledge base's folder is called. It is written here and nowhere else
   in Protocol (compiler/lib/folder_rules.ml), and all that names the folder or
   what is in it takes it from here. *)
let folder = ".xyno"
let project_file = folder ^ "/config.yaml"
let stack = folder ^ "/stack"
let knowledge_base = stack ^ "/knowledge-base.yaml"
let knowledge_index = stack ^ "/index.yaml"
let inference name = stack ^ "/inference/" ^ name ^ ".yaml"

let v =
  Author.table "archivist" "layout" ~stamp
    {
      comment =
        "What a knowledge base's folder is called, where each thing in it is, \
         and where the Archivist keeps the record on disk (ARCHIVIST.md § The \
         record on disk), as far as a reader of its files needs it. `folder` \
         is the folder's name: it is at the top of the working tree, and a \
         directory that holds it is a knowledge base's root. `projectFile` and \
         `stack` are in the working tree too: the project file, which \
         definitions/schemas/kb_identity/project_config.ml holds, and the \
         stack's `directory` with its documents \
         (definitions/schemas/stack/README.md), which the launcher reads and \
         the Archivist does not. An `inference` document's `{inferenceName}` \
         is its `metadata.name`. The rest is the record's: each file's tree, \
         `root` (the working tree) or `stateHome` (the state directory), and \
         its path in that tree. A path's `{resourceId}` is the resource's id, \
         `{conversationId}` the conversation's, `{didHash}` the SHA-256 of a \
         principal's DID, and `{uriHash}` of a storage-uri entry's `uri`, each \
         of its UTF-8 bytes and in lowercase hex, and its `{shard}` the \
         two-level shard, `<ab>/<cd>`, of the key the file is filed by (the \
         resource id, the conversation's, the DID, or the entry's `uri`), as \
         definitions/tables/archivist/shard_cases.ml states the arithmetic. \
         `streams` is each kind of stream: its `name`, whose `{resourceId}` is \
         the resource's id, whose `{principalDid}` is the principal's DID, as \
         it is spelled, and whose `{conversationId}` is the conversation's id, \
         and its directory, at `path`. A stream is the event files of its \
         directory, named by `eventFile`, numbered from `first` in `digits` \
         decimal digits, each holding at most `maxEvents` events, the next \
         event opening the next file; each line of one is a stored event, \
         compact JSON ended by a single newline, as `storedEvent` names it. A \
         conversation's directory also holds its messages' files, and no other \
         stream's holds anything else. `chosenFiles` is where the file of a \
         resource is when the Archivist chooses its place: a `message`'s, \
         filed by its conversation's id, a `givenText`'s, which is not \
         sharded, and an `anchoredText`'s, filed by the id of the resource it \
         is of and named by the content it was read from, whose checksum is \
         its `{contentChecksum}`. A given text's is its own. A resource's view \
         is JSON indented by two spaces, as `view.schema` names it, and so is \
         each of `projections`, what the vocabulary's stream and the \
         principals' add up to, as its `schema` names it, and each entry of \
         the storage-uri index, as `storageUriIndex.schema` names it; a \
         projection file that is absent reads as empty.";
      folder;
      project_file;
      stack =
        {
          directory = stack;
          knowledge_base;
          knowledge_index;
          inference = inference "{inferenceName}";
        };
      streams =
        {
          resource =
            {
              name = "resources/{resourceId}";
              tree = Root;
              path = folder ^ "/events/{shard}/{resourceId}";
            };
          vocabulary =
            { name = "vocabulary"; tree = Root; path = folder ^ "/vocabulary" };
          principal =
            {
              name = "principals/{principalDid}";
              tree = Root;
              path = folder ^ "/principals/{shard}/{didHash}";
            };
          conversation =
            {
              name = "conversations/{conversationId}";
              tree = Root;
              path = folder ^ "/conversations/{shard}/{conversationId}";
            };
        };
      chosen_files =
        {
          message =
            {
              tree = Root;
              path =
                folder ^ "/conversations/{shard}/{conversationId}/{resourceId}";
            };
          given_text =
            {
              tree = Root;
              path = folder ^ "/conversations/given/{contentChecksum}";
            };
          anchored_text =
            {
              tree = Root;
              path =
                folder
                ^ "/anchored-text/{shard}/{resourceId}/{contentChecksum}.json";
            };
        };
      event_file =
        {
          name = "events-{number}.jsonl";
          digits = 6;
          first = 1;
          max_events = 10000;
        };
      stored_event =
        Author.schema
          ~ref_:(Author.ref Definitions_schemas.Stored_event_response.v)
          ();
      view =
        {
          tree = State_home;
          path = "resources/{shard}/{resourceId}.json";
          schema =
            Author.schema
              ~ref_:(Author.ref Definitions_schemas.Resource_view.v)
              ();
        };
      projections =
        {
          tree = State_home;
          path = "projections";
          files =
            [
              {
                name = "entitytypes.json";
                schema =
                  Author.schema
                    ~ref_:
                      (Author.ref Definitions_schemas.Entity_types_projection.v)
                    ();
              };
              {
                name = "tagschemas.json";
                schema =
                  Author.schema
                    ~ref_:
                      (Author.ref Definitions_schemas.Tag_schemas_projection.v)
                    ();
              };
              {
                name = "profiles.json";
                schema =
                  Author.schema
                    ~ref_:(Author.ref Definitions_schemas.Profiles_projection.v)
                    ();
              };
            ];
        };
      storage_uri_index =
        {
          tree = State_home;
          path = "projections/storage-uri/{shard}/{uriHash}.json";
          schema =
            Author.schema
              ~ref_:(Author.ref Definitions_schemas.Storage_uri_entry.v)
              ();
        };
    }
