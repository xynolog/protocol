open Xynolog_protocol_schema

let v =
  Author.table_schema "archivist" "layout"
    (Author.schema
       ~description:
         "definitions/tables/archivist/layout.ml: what a knowledge base's \
          folder is called, where each thing in it is, and where the Archivist \
          keeps the record on disk."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "folder",
             Author.schema
               ~description:
                 "What a knowledge base's folder is called. It is at the top \
                  of the working tree."
               ~type_:[ String ] ~pattern:"^\\.[a-z]+$" () );
           ( "projectFile",
             Author.schema
               ~description:
                 "The project file's path in the working tree, `/`-separated, \
                  as each path here is."
               ~type_:[ String ] ~pattern:"^[^{}]*\\.yaml$" () );
           ( "stack",
             Author.schema
               ~description:
                 "Where the stack's documents are in the working tree: the \
                  launcher reads them, and the Archivist does not."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "directory",
                     Author.schema ~description:"The directory they are in."
                       ~type_:[ String ] ~pattern:"^[^{}]*$" () );
                   ( "knowledgeBase",
                     Author.schema ~description:"The KnowledgeBase document."
                       ~type_:[ String ] ~pattern:"^[^{}]*\\.yaml$" () );
                   ( "knowledgeIndex",
                     Author.schema ~description:"The KnowledgeIndex document."
                       ~type_:[ String ] ~pattern:"^[^{}]*\\.yaml$" () );
                   ( "inference",
                     Author.schema
                       ~description:
                         "An Inference document, by its `metadata.name`."
                       ~type_:[ String ]
                       ~pattern:"^[^{}]*/\\{inferenceName\\}\\.yaml$" () );
                 ]
               ~required:
                 [ "directory"; "knowledgeBase"; "knowledgeIndex"; "inference" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "streams",
             Author.schema
               ~description:
                 "Each kind of stream the record has, as \
                  definitions/tables/bus/registry.ml says which kind an event \
                  is in: what a stream of it is called, and its directory."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "resource",
                     Author.schema
                       ~description:
                         "A resource's stream. Its directory also holds the \
                          resource's anchored texts, each named by the content \
                          it was read from, which is no event file's name."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "name",
                             Author.schema
                               ~description:
                                 "The stream's name: what follows the \
                                  knowledge base's DID and a `/` in a link to \
                                  what it is of."
                               ~type_:[ String ]
                               ~pattern:"^[^{}/]+/\\{resourceId\\}$" () );
                           ( "tree",
                             Author.schema
                               ~description:
                                 "The tree the file is in: `root`, the working \
                                  tree, or `stateHome`, the state directory."
                               ~type_:[ String ]
                               ~enum:
                                 [
                                   String_literal "root";
                                   String_literal "stateHome";
                                 ]
                               () );
                           ( "path",
                             Author.schema
                               ~description:
                                 "Its path in its tree, `/`-separated."
                               ~type_:[ String ]
                               ~pattern:"^[^{}]*\\{shard\\}/\\{resourceId\\}$"
                               () );
                         ]
                       ~required:[ "name"; "tree"; "path" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "vocabulary",
                     Author.schema
                       ~description:
                         "The vocabulary's stream. There is one, so it is not \
                          sharded."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "name",
                             Author.schema
                               ~description:
                                 "The stream's name, as a resource's is."
                               ~type_:[ String ] ~pattern:"^[^{}/]+$" () );
                           ( "tree",
                             Author.schema
                               ~ref_:
                                 (Author.local
                                    "/properties/streams/properties/resource/properties/tree")
                               () );
                           ( "path",
                             Author.schema
                               ~description:
                                 "Its path in its tree, `/`-separated."
                               ~type_:[ String ] ~pattern:"^[^{}]*$" () );
                         ]
                       ~required:[ "name"; "tree"; "path" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "principal",
                     Author.schema
                       ~description:"A person's stream, or an agent's."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "name",
                             Author.schema
                               ~description:
                                 "The stream's name, as a resource's is."
                               ~type_:[ String ]
                               ~pattern:"^[^{}/]+/\\{principalDid\\}$" () );
                           ( "tree",
                             Author.schema
                               ~ref_:
                                 (Author.local
                                    "/properties/streams/properties/resource/properties/tree")
                               () );
                           ( "path",
                             Author.schema
                               ~description:
                                 "Its path in its tree, `/`-separated."
                               ~type_:[ String ]
                               ~pattern:"^[^{}]*\\{shard\\}/\\{didHash\\}$" ()
                           );
                         ]
                       ~required:[ "name"; "tree"; "path" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "conversation",
                     Author.schema
                       ~description:
                         "A conversation's stream. Its directory also holds \
                          the files of the conversation's messages, each named \
                          by its resource's id, which is no event file's name."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "name",
                             Author.schema
                               ~description:
                                 "The stream's name, as a resource's is."
                               ~type_:[ String ]
                               ~pattern:"^[^{}/]+/\\{conversationId\\}$" () );
                           ( "tree",
                             Author.schema
                               ~ref_:
                                 (Author.local
                                    "/properties/streams/properties/resource/properties/tree")
                               () );
                           ( "path",
                             Author.schema
                               ~description:
                                 "Its path in its tree, `/`-separated."
                               ~type_:[ String ]
                               ~pattern:
                                 "^[^{}]*\\{shard\\}/\\{conversationId\\}$"
                               () );
                         ]
                       ~required:[ "name"; "tree"; "path" ]
                       ~additional_properties:(Boolean_schema false) () );
                 ]
               ~required:
                 [ "resource"; "vocabulary"; "principal"; "conversation" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "chosenFiles",
             Author.schema
               ~description:
                 "Where the file of a resource is, when the Archivist chooses \
                  its place and no sender names one."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "message",
                     Author.schema
                       ~description:
                         "A message of a conversation, in the conversation's \
                          directory."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "tree",
                             Author.schema
                               ~ref_:
                                 (Author.local
                                    "/properties/streams/properties/resource/properties/tree")
                               () );
                           ( "path",
                             Author.schema
                               ~description:
                                 "Its path in its tree, `/`-separated."
                               ~type_:[ String ]
                               ~pattern:
                                 "^[^{}]*\\{shard\\}/\\{conversationId\\}/\\{resourceId\\}$"
                               () );
                         ]
                       ~required:[ "tree"; "path" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "givenText",
                     Author.schema
                       ~description:
                         "A text given to a model: its instructions, or its \
                          tool definitions."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "tree",
                             Author.schema
                               ~ref_:
                                 (Author.local
                                    "/properties/streams/properties/resource/properties/tree")
                               () );
                           ( "path",
                             Author.schema
                               ~description:
                                 "Its path in its tree, `/`-separated."
                               ~type_:[ String ]
                               ~pattern:"^[^{}]*/\\{contentChecksum\\}$" () );
                         ]
                       ~required:[ "tree"; "path" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "anchoredText",
                     Author.schema
                       ~description:
                         "The anchored text of one content of a resource, \
                          which has at most one: it is in the resource's \
                          directory, named by that content's checksum."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "tree",
                             Author.schema
                               ~ref_:
                                 (Author.local
                                    "/properties/streams/properties/resource/properties/tree")
                               () );
                           ( "path",
                             Author.schema
                               ~description:
                                 "Its path in its tree, `/`-separated."
                               ~type_:[ String ]
                               ~pattern:
                                 "^[^{}]*\\{shard\\}/\\{resourceId\\}/\\{contentChecksum\\}\\.json$"
                               () );
                         ]
                       ~required:[ "tree"; "path" ]
                       ~additional_properties:(Boolean_schema false) () );
                 ]
               ~required:[ "message"; "givenText"; "anchoredText" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "eventFile",
             Author.schema ~description:"The files of a stream."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "name",
                     Author.schema
                       ~description:
                         "A file's name, `{number}` its number in `digits` \
                          decimal digits."
                       ~type_:[ String ] ~pattern:"^[^{}/]*\\{number\\}[^{}/]*$"
                       () );
                   ( "digits",
                     Author.schema
                       ~description:
                         "How many decimal digits a file's number is written \
                          in, with leading zeros."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                   ( "first",
                     Author.schema
                       ~description:
                         "The first file's number. It is created, empty, with \
                          the stream's directory."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                   ( "maxEvents",
                     Author.schema ~description:"The most events a file holds."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:[ "name"; "digits"; "first"; "maxEvents" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "storedEvent",
             Author.schema ~ref_:(Author.ref Json_schema.v)
               ~description:
                 "The schema a stored event, one line of an event file, is."
               () );
           ( "view",
             Author.schema
               ~description:"A resource's view, in the state directory."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "tree",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/streams/properties/resource/properties/tree")
                       () );
                   ( "path",
                     Author.schema
                       ~description:"Its path in its tree, `/`-separated."
                       ~type_:[ String ]
                       ~pattern:"^[^{}]*\\{shard\\}/\\{resourceId\\}[^{}/]*$" ()
                   );
                   ( "schema",
                     Author.schema ~ref_:(Author.ref Json_schema.v)
                       ~description:"The schema a view is." () );
                 ]
               ~required:[ "tree"; "path"; "schema" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "projections",
             Author.schema
               ~description:
                 "The projections of what the vocabulary's stream and the \
                  principals' add up to, in the state directory."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "tree",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/streams/properties/resource/properties/tree")
                       () );
                   ( "path",
                     Author.schema
                       ~description:
                         "The directory that holds them, in its tree, \
                          `/`-separated."
                       ~type_:[ String ] ~pattern:"^[^{}]*$" () );
                   ( "files",
                     Author.schema ~description:"Each projection's file."
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~type_:[ Object ]
                            ~properties:
                              [
                                ( "name",
                                  Author.schema ~description:"The file's name."
                                    ~type_:[ String ]
                                    ~pattern:"^[^{}/]+\\.json$" () );
                                ( "schema",
                                  Author.schema ~ref_:(Author.ref Json_schema.v)
                                    ~description:"The schema the projection is."
                                    () );
                              ]
                            ~required:[ "name"; "schema" ]
                            ~additional_properties:(Boolean_schema false) ())
                       ~min_items:1 () );
                 ]
               ~required:[ "tree"; "path"; "files" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "storageUriIndex",
             Author.schema
               ~description:
                 "An entry of the storage-uri index, which names the resource \
                  that holds the file at a storage URI, as its display or as \
                  another of its representations."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "tree",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/streams/properties/resource/properties/tree")
                       () );
                   ( "path",
                     Author.schema
                       ~description:"Its path in its tree, `/`-separated."
                       ~type_:[ String ]
                       ~pattern:"^[^{}]*\\{shard\\}/\\{uriHash\\}[^{}/]*$" () );
                   ( "schema",
                     Author.schema ~ref_:(Author.ref Json_schema.v)
                       ~description:"The schema an entry is." () );
                 ]
               ~required:[ "tree"; "path"; "schema" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:
         [
           "$comment";
           "folder";
           "projectFile";
           "stack";
           "streams";
           "chosenFiles";
           "eventFile";
           "storedEvent";
           "view";
           "projections";
           "storageUriIndex";
         ]
       ~additional_properties:(Boolean_schema false) ())
