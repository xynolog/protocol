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

(* The directory of each kind of stream. *)
let resource_stream = folder ^ "/resources/{shard}/{resourceId}"
let vocabulary_stream = folder ^ "/vocabulary"
let principal_stream = folder ^ "/principals/{shard}/{didHash}"
let conversation_stream = folder ^ "/conversations/{shard}/{conversationId}"
let given_text = folder ^ "/conversations/given/{contentChecksum}"
let anchored_text = resource_stream ^ "/{contentChecksum}.json"

let event_file =
  { name = "events-{number}.jsonl"; digits = 6; first = 1; max_events = 10000 }

let is schema = Author.schema ~ref_:(Author.ref schema) ()

(* A text that [pattern] matches whole. No pattern here counts with a brace: an
   SDK reads one in a service's table as a part to be filled. *)
let spelled pattern =
  Author.schema ~type_:[ String ] ~pattern:("^" ^ pattern ^ "$") ()

let times count one = String.concat "" (List.init count (fun _ -> one))
let hex count = times count "[0-9a-f]"

(* What fills a path's {shard}, and its {resourceId}, wherever it is. *)
let shard =
  {
    name = "shard";
    what =
      "The two-level shard, `<ab>/<cd>`, of the key the file is filed by, as \
       definitions/tables/archivist/shard_cases.ml states the arithmetic.";
    schema = spelled (hex 2 ^ "/" ^ hex 2);
  }

let resource_id =
  {
    name = "resourceId";
    what = "The resource's id.";
    schema = is Definitions_schemas.Resource_id.v;
  }

(* A SHA-256 as Representation.checksum spells it, without the brace. The
   harness works out each one in the example, and holds its place to this. *)
let sha256 =
  Author.schema ~type_:[ String ] ~pattern:"^[0-9a-f]+$" ~min_length:64
    ~max_length:64 ()

let document ?(required = false) what path schema =
  {
    what;
    path;
    sharded_by = None;
    encoding = Yaml;
    schema = Some (is schema);
    written_by = Person;
    change = Written_over;
    required;
  }

let events ?sharded_by what directory =
  {
    what;
    path = directory ^ "/{eventFile}";
    sharded_by;
    encoding = Json_lines;
    schema = Some (is Definitions_schemas.Stored_event_response.v);
    written_by = Archivist;
    change = Appended;
    required = false;
  }

let v =
  Author.table "archivist" "layout" ~stamp
    {
      comment =
        "What a knowledge base's folder is called, and every kind of file in \
         it. `folder` is at the top of the working tree, and a directory that \
         holds it is a knowledge base's root. `files` is the whole list: a \
         file in the folder that is of no kind there is no part of a knowledge \
         base, and whoever reads the folder passes over it, but for an event \
         file where no stream is, which the Archivist refuses to start on \
         (ARCHIVIST.md § Boot and shutdown). `holes` says what fills each part \
         of a path that is in braces: `{shard}`, `{resourceId}`, \
         `{conversationId}`, `{didHash}`, `{contentChecksum}`, \
         `{inferenceName}` and `{eventFile}`. `streams` is each kind of \
         stream: its `name`, whose `{resourceId}` is the resource's id, whose \
         `{principalDid}` is the principal's DID, as it is spelled, and whose \
         `{conversationId}` is the conversation's id, and the `directory` its \
         event files are in. An event file is named as `eventFile` says, its \
         `{number}` counted from `first` in `digits` decimal digits. It holds \
         at most `maxEvents` events, and the next event opens the next file. \
         Beside a resource's event files are its anchored texts, and beside a \
         conversation's its messages: neither is ever named as an event file \
         is. What the Archivist makes of the record is in no knowledge base's \
         folder: definitions/tables/archivist/derived.ml lists it.";
      folder;
      files =
        {
          project_file =
            document ~required:true
              "The project file: the knowledge base's name, its identity, and \
               whether its changes are staged in git. The Archivist starts on \
               a folder that holds this alone."
              project_file Definitions_schemas.Project_config.v;
          knowledge_base =
            document
              "The stack's KnowledgeBase document. The launcher starts no \
               stack without this one, the KnowledgeIndex and an Inference."
              knowledge_base Definitions_schemas.Stack_knowledge_base.v;
          knowledge_index =
            document "The stack's KnowledgeIndex document." knowledge_index
              Definitions_schemas.Knowledge_index.v;
          inference =
            document
              "An Inference document of the stack's. There may be several, \
               each named by its `metadata.name`."
              (inference "{inferenceName}")
              Definitions_schemas.Inference.v;
          resource_events =
            events ~sharded_by:Resource_id
              "The events of one resource: what was made, marked and done of \
               it."
              resource_stream;
          vocabulary_events =
            events
              "The events of the knowledge base's vocabulary: its entity types \
               and its tag schemas."
              vocabulary_stream;
          principal_events =
            events ~sharded_by:Principal_did
              "The events of one principal, a person or an agent: what they \
               are called. The events say whose they are."
              principal_stream;
          conversation_events =
            events ~sharded_by:Conversation_id
              "The events of one conversation: its turns and its runs."
              conversation_stream;
          message =
            {
              what =
                "A message of a conversation, in the conversation's directory: \
                 its name is the id of the resource it is.";
              path = conversation_stream ^ "/{resourceId}";
              sharded_by = Some Conversation_id;
              encoding = Bytes;
              schema = None;
              written_by = Archivist;
              change = Never;
              required = false;
            };
          given_text =
            {
              what =
                "A text given to a model: its instructions, byte for byte as \
                 they were sent, or its tool definitions, as canonical JSON. \
                 It is named by its own checksum.";
              path = given_text;
              sharded_by = None;
              encoding = Text;
              schema = None;
              written_by = Archivist;
              change = Never;
              required = false;
            };
          anchored_text =
            {
              what =
                "The anchored text of one content of a resource, which has at \
                 most one: it is in the resource's directory, named by that \
                 content's checksum.";
              path = anchored_text;
              sharded_by = Some Resource_id;
              encoding = Json;
              schema = Some (is Definitions_schemas.Page_anchored_text.v);
              written_by = Archivist;
              change = Written_over;
              required = false;
            };
        };
      holes =
        [
          shard;
          resource_id;
          {
            name = "conversationId";
            what = "The conversation's id.";
            schema = is Definitions_schemas.Conversation_id.v;
          };
          {
            name = "didHash";
            what =
              "The SHA-256 of the UTF-8 bytes of the principal's DID, in \
               lowercase hex.";
            schema = sha256;
          };
          {
            name = "contentChecksum";
            what = "The SHA-256 of the content's bytes, in lowercase hex.";
            schema = sha256;
          };
          {
            name = "inferenceName";
            what = "The document's `metadata.name`.";
            schema =
              Author.schema
                ~ref_:
                  (Author.ref_at Definitions_schemas.Metadata.v
                     "/properties/name")
                ();
          };
          {
            name = "eventFile";
            what = "An event file's name, as `eventFile` says.";
            schema =
              (match String.split_on_char '{' event_file.name with
              | [ before; rest ] ->
                  let after =
                    String.sub rest (String.length "number}")
                      (String.length rest - String.length "number}")
                  in
                  let literal text =
                    String.concat "\\." (String.split_on_char '.' text)
                  in
                  spelled
                    (literal before
                    ^ times event_file.digits "[0-9]"
                    ^ literal after)
              | _ -> invalid_arg event_file.name);
          };
        ];
      stack_directory = stack;
      streams =
        {
          resource =
            { name = "resources/{resourceId}"; directory = resource_stream };
          vocabulary = { name = "vocabulary"; directory = vocabulary_stream };
          principal =
            { name = "principals/{principalDid}"; directory = principal_stream };
          conversation =
            {
              name = "conversations/{conversationId}";
              directory = conversation_stream;
            };
        };
      event_file;
    }
