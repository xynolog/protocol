open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "VectorStore"
    (Author.schema ~title:"VectorStore"
       ~description:
         "The vector store the launcher runs for the knowledge bases on a \
          machine, each knowledge base's index in collections of its own. It \
          belongs to no knowledge base, so its document is kept in the \
          launcher's state home, in `stack/vectors.yaml`, not in a knowledge \
          base's repository. A knowledge base keeps its index in it by naming \
          `shared` at `spec.vectors`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Stack_api_version.v) () );
           ( "kind",
             Author.schema ~type_:[ String ]
               ~const:(String_literal "VectorStore") () );
           ("metadata", Author.schema ~ref_:(Author.ref Metadata.v) ());
           ( "spec",
             Author.schema
               ~description:"The vector store, and where it is published."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "type",
                     Author.schema
                       ~description:"The vector store's driver: `qdrant`."
                       ~type_:[ String ] ~min_length:1 () );
                   ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                   ("resources", Author.schema ~ref_:(Author.ref Resources.v) ());
                   ( "port",
                     Author.schema
                       ~description:
                         "The port the vector store is published on, on this \
                          machine, where every knowledge base's Smelter and \
                          Librarian reach it."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
                 ]
               ~required:[ "type"; "image"; "resources"; "port" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "apiVersion"; "kind"; "metadata"; "spec" ]
       ~additional_properties:(Boolean_schema false) ())
