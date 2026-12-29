open Xynolog_protocol_schema

let enum words = List.map (fun word -> Schema.String_literal word) words

let v =
  Author.schema_file "archivist" "KnowledgeBaseFile"
    (Author.schema
       ~description:
         "One kind of file in a knowledge base's folder, as `files` in \
          definitions/tables/archivist/layout.ml lists them: where a file of \
          the kind is, what it holds, who writes it, and whether it may \
          change."
       ~type_:[ Object ]
       ~properties:
         [
           ( "what",
             Author.schema ~description:"What a file of the kind is, in prose."
               ~type_:[ String ] ~pattern:"\\S" () );
           ( "path",
             Author.schema
               ~description:
                 "Its whole path from the root of the working tree, \
                  `/`-separated. What fills each part in braces is in the \
                  table's `holes`."
               ~type_:[ String ] ~min_length:1 () );
           ( "shardedBy",
             Author.schema
               ~description:
                 "The key whose shard is in the path: the id of the resource \
                  or of the conversation it is filed by, or a principal's DID. \
                  Absent where the path has no shard."
               ~type_:[ String ]
               ~enum:(enum [ "resourceId"; "conversationId"; "principalDid" ])
               () );
           ( "encoding",
             Author.schema
               ~description:
                 "How its bytes are read. `yaml` and `json`: one value. \
                  `jsonLines`: one value to a line, compact JSON, each line \
                  ended by a single newline. `text`: UTF-8. `bytes`: as the \
                  event that records the file says, by its media type."
               ~type_:[ String ]
               ~enum:(enum [ "yaml"; "json"; "jsonLines"; "text"; "bytes" ])
               () );
           ( "schema",
             Author.schema ~ref_:(Author.ref Json_schema.v)
               ~description:
                 "The schema its value is, or each line's. Absent where it \
                  holds no value: where it is `text` or `bytes`."
               () );
           ( "writtenBy",
             Author.schema
               ~description:
                 "`archivist`: the Archivist, and nobody else. `person`: a \
                  person, by hand or with a tool of theirs."
               ~type_:[ String ]
               ~enum:(enum [ "archivist"; "person" ])
               () );
           ( "change",
             Author.schema
               ~description:
                 "Whether a file that is there may change. `appended`: it \
                  grows, and what is in it stays. `writtenOver`: a later one \
                  takes its place. `never`: what is recorded of it is so for \
                  good, and other bytes in its place are a crash's or a \
                  hand's."
               ~type_:[ String ]
               ~enum:(enum [ "appended"; "writtenOver"; "never" ])
               () );
           ( "required",
             Author.schema
               ~description:
                 "Whether a folder without one is no knowledge base's."
               ~type_:[ Boolean ] () );
         ]
       ~required:
         [ "what"; "path"; "encoding"; "writtenBy"; "change"; "required" ]
       ~additional_properties:(Boolean_schema false) ())
