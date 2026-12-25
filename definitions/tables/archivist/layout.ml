open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_layout

let v =
  Author.table "archivist" "layout" ~stamp
    {
      comment =
        "Where the Archivist keeps the record on disk (ARCHIVIST.md § The \
         record on disk), as far as a reader of its files needs it: each \
         file's tree, `root` (the working tree), `stateHome` (the state \
         directory) or `anchoredTextDir` (the anchored-text store), and its \
         path in that tree. A path's `{resourceId}` is the resource's id, \
         `{conversationId}` the conversation's, `{didHash}` the SHA-256 of a \
         principal's DID, and `{uriHash}` of a storage-uri entry's `uri`, each \
         of its UTF-8 bytes and in lowercase hex, `{contentChecksum}` a \
         content checksum, and its `{shard}` the two-level shard, `<ab>/<cd>`, \
         of the key the file is filed by (the resource id, the conversation's, \
         the DID, the entry's `uri`, or the checksum), as \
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
         is of. A resource's view is JSON indented by two spaces, as \
         `view.schema` names it, and so is each of `projections`, what the \
         vocabulary's stream and the principals' add up to, as its `schema` \
         names it, and each entry of the storage-uri index, as \
         `storageUriIndex.schema` names it; a projection file that is absent \
         reads as empty. An anchored-text entry is compact JSON, as \
         `anchoredTextEntry.schema` names it. The stamp its entries are taken \
         under is the file `anchoredTextStamp`: the stamp alone, as \
         AnchoredTextStamp's `stamp` is, followed by a newline.";
      streams =
        {
          resource =
            {
              name = "resources/{resourceId}";
              tree = Root;
              path = ".xynolog/events/{shard}/{resourceId}";
            };
          vocabulary =
            { name = "vocabulary"; tree = Root; path = ".xynolog/vocabulary" };
          principal =
            {
              name = "principals/{principalDid}";
              tree = Root;
              path = ".xynolog/principals/{shard}/{didHash}";
            };
          conversation =
            {
              name = "conversations/{conversationId}";
              tree = Root;
              path = ".xynolog/conversations/{shard}/{conversationId}";
            };
        };
      chosen_files =
        {
          message =
            {
              tree = Root;
              path =
                ".xynolog/conversations/{shard}/{conversationId}/{resourceId}";
            };
          given_text =
            {
              tree = Root;
              path = ".xynolog/conversations/given/{contentChecksum}";
            };
          anchored_text =
            {
              tree = Root;
              path = ".xynolog/anchored-text/{shard}/{resourceId}.json";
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
      anchored_text_entry =
        {
          tree = Anchored_text_dir;
          path = "{shard}/{contentChecksum}.json";
          schema =
            Author.schema
              ~ref_:(Author.ref Definitions_schemas.Anchored_text_entry.v)
              ();
        };
      anchored_text_stamp = { tree = Anchored_text_dir; path = "STAMP" };
    }
