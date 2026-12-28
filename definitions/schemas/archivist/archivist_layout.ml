open Xynolog_protocol_schema

let kinds =
  [
    "projectFile";
    "knowledgeBase";
    "knowledgeIndex";
    "inference";
    "resourceEvents";
    "vocabularyEvents";
    "principalEvents";
    "conversationEvents";
    "message";
    "givenText";
    "anchoredText";
  ]

let v =
  Author.table_schema "archivist" "layout"
    (Author.schema
       ~description:
         "definitions/tables/archivist/layout.ml: what a knowledge base's \
          folder is called, and every kind of file in it."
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
           ( "files",
             Author.schema
               ~description:
                 "Every kind of file in the folder, by its name. A file there \
                  that is of none of them is no part of a knowledge base."
               ~type_:[ Object ]
               ~properties:
                 (List.map
                    (fun kind ->
                      ( kind,
                        Author.schema
                          ~ref_:(Author.ref Knowledge_base_file.v)
                          () ))
                    kinds)
               ~required:kinds ~additional_properties:(Boolean_schema false) ()
           );
           ( "holes",
             Author.schema
               ~description:"What fills each part of a path that is in braces."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Path_hole.v) ())
               ~min_items:1 () );
           ( "stackDirectory",
             Author.schema
               ~description:
                 "The directory the stack's documents are in, from the root of \
                  the working tree. The launcher reads them, and the Archivist \
                  does not."
               ~type_:[ String ] ~pattern:"^[^{}]*$" () );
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
                     Author.schema ~description:"A resource's stream."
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
                           ( "directory",
                             Author.schema
                               ~description:
                                 "Its directory, from the root of the working \
                                  tree."
                               ~type_:[ String ]
                               ~pattern:"^[^{}]*\\{shard\\}/\\{resourceId\\}$"
                               () );
                         ]
                       ~required:[ "name"; "directory" ]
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
                           ( "directory",
                             Author.schema
                               ~description:
                                 "Its directory, from the root of the working \
                                  tree."
                               ~type_:[ String ] ~pattern:"^[^{}]*$" () );
                         ]
                       ~required:[ "name"; "directory" ]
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
                           ( "directory",
                             Author.schema
                               ~description:
                                 "Its directory, from the root of the working \
                                  tree."
                               ~type_:[ String ]
                               ~pattern:"^[^{}]*\\{shard\\}/\\{didHash\\}$" ()
                           );
                         ]
                       ~required:[ "name"; "directory" ]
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
                           ( "directory",
                             Author.schema
                               ~description:
                                 "Its directory, from the root of the working \
                                  tree."
                               ~type_:[ String ]
                               ~pattern:
                                 "^[^{}]*\\{shard\\}/\\{conversationId\\}$"
                               () );
                         ]
                       ~required:[ "name"; "directory" ]
                       ~additional_properties:(Boolean_schema false) () );
                 ]
               ~required:
                 [ "resource"; "vocabulary"; "principal"; "conversation" ]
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
         ]
       ~required:
         [
           "$comment";
           "folder";
           "files";
           "holes";
           "stackDirectory";
           "streams";
           "eventFile";
         ]
       ~additional_properties:(Boolean_schema false) ())
