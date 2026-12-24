open Xynolog_protocol_schema

let v =
  Author.table_schema "archivist" "layout"
    (Author.schema
       ~description:
         "definitions/tables/archivist/layout.ml: where the Archivist keeps \
          the record on disk."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "eventStream",
             Author.schema
               ~description:
                 "A resource's event stream: a directory of event files."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "tree",
                     Author.schema
                       ~description:
                         "The tree the file is in: `root`, the working tree, \
                          `stateHome`, the state directory, or \
                          `anchoredTextDir`, the anchored-text store."
                       ~type_:[ String ]
                       ~enum:
                         [
                           String_literal "root";
                           String_literal "stateHome";
                           String_literal "anchoredTextDir";
                         ]
                       () );
                   ( "path",
                     Author.schema
                       ~description:"Its path in its tree, `/`-separated."
                       ~type_:[ String ]
                       ~pattern:"^[^{}]*\\{shard\\}/\\{resourceId\\}$" () );
                 ]
               ~required:[ "tree"; "path" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "systemStream",
             Author.schema
               ~description:
                 "The knowledge base's own stream, of the events that name no \
                  resource. It is not sharded."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "tree",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/eventStream/properties/tree")
                       () );
                   ( "path",
                     Author.schema
                       ~description:"Its path in its tree, `/`-separated."
                       ~type_:[ String ] ~pattern:"^[^{}]*$" () );
                 ]
               ~required:[ "tree"; "path" ]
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
                         (Author.local "/properties/eventStream/properties/tree")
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
           ( "systemProjections",
             Author.schema
               ~description:
                 "The projections of what the `__system__` stream adds up to, \
                  in the state directory."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "tree",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/eventStream/properties/tree")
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
                         (Author.local "/properties/eventStream/properties/tree")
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
           ( "anchoredTextEntry",
             Author.schema
               ~description:
                 "An entry of the anchored-text store, keyed by the checksum \
                  of the content it was extracted from."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "tree",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/eventStream/properties/tree")
                       () );
                   ( "path",
                     Author.schema
                       ~description:"Its path in its tree, `/`-separated."
                       ~type_:[ String ]
                       ~pattern:
                         "^[^{}]*\\{shard\\}/\\{contentChecksum\\}[^{}/]*$"
                       () );
                   ( "schema",
                     Author.schema ~ref_:(Author.ref Json_schema.v)
                       ~description:"The schema an entry is." () );
                 ]
               ~required:[ "tree"; "path"; "schema" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "anchoredTextStamp",
             Author.schema
               ~description:
                 "The file holding the stamp the anchored-text store's entries \
                  are taken under: the stamp, followed by a newline."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "tree",
                     Author.schema
                       ~ref_:
                         (Author.local "/properties/eventStream/properties/tree")
                       () );
                   ( "path",
                     Author.schema
                       ~description:"Its path in its tree, `/`-separated."
                       ~type_:[ String ] ~pattern:"^[^{}]*$" () );
                 ]
               ~required:[ "tree"; "path" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:
         [
           "$comment";
           "eventStream";
           "systemStream";
           "eventFile";
           "storedEvent";
           "view";
           "systemProjections";
           "storageUriIndex";
           "anchoredTextEntry";
           "anchoredTextStamp";
         ]
       ~additional_properties:(Boolean_schema false) ())
