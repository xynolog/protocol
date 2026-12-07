open Xynolog_protocol_schema

let v =
  Author.component "KnowledgeGraphViews"
    (Author.schema
       ~description:
         "The flat views of a knowledge graph's main resource: what it is \
          connected to, which resources cite it, and the entity types of the \
          other annotations on it. No message carries them: each reader \
          derives them from the graph, as \
          definitions/tables/librarian/derive_views_cases.ml states."
       ~type_:[ Object ]
       ~properties:
         [
           ( "connections",
             Author.schema
               ~description:
                 "One for each edge from the main resource that is no \
                  citation, in the order of the edges."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Graph_connection.v) ())
               () );
           ( "citedBy",
             Author.schema
               ~description:
                 "One for each resource that cites the main resource, in the \
                  order of its first citation."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Graph_citer.v) ())
               () );
           ( "citedByCount",
             Author.schema
               ~description:"How many resources cite the main resource."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "siblingEntityTypes",
             Author.schema
               ~description:
                 "The entity types of the annotations on the main resource but \
                  the focal one, each once, in the order they are first \
                  stated."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
         ]
       ~required:
         [ "connections"; "citedBy"; "citedByCount"; "siblingEntityTypes" ]
       ~additional_properties:(Boolean_schema false) ())
