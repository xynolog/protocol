open Xynolog_protocol_schema

let most_suggestions = 3
let most_entity_types = 100

let v =
  Author.component "GatheredContext"
    (Author.schema
       ~description:
         "Context gathered for a gather.* call — consumed by yield.* \
          (generation) and the matcher. A shared base (graph, semanticContext, \
          metadata, inferredRelationshipSummary) plus a discriminated `focus` \
          that names the anchor: an annotation or a whole resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "focus",
             Author.schema
               ~description:"The gather anchor. Discriminated on `kind`."
               ~one_of:
                 [
                   Author.schema ~description:"Annotation-anchored focus."
                     ~type_:[ Object ]
                     ~properties:
                       [
                         ( "kind",
                           Author.schema ~type_:[ String ]
                             ~enum:[ String_literal "annotation" ]
                             () );
                         ( "annotation",
                           Author.schema ~ref_:(Author.ref Annotation.v)
                             ~description:
                               "The annotation this context was gathered for"
                             () );
                         ( "sourceResource",
                           Author.schema
                             ~ref_:(Author.ref Resource_descriptor.v)
                             ~description:
                               "The resource containing the annotation"
                             () );
                         ( "selected",
                           Author.schema
                             ~description:
                               "Text context around the annotation target"
                             ~type_:[ Object ]
                             ~properties:
                               [
                                 ( "before",
                                   Author.schema
                                     ~description:
                                       "Text appearing before the selected \
                                        passage"
                                     ~type_:[ String ] () );
                                 ( "text",
                                   Author.schema
                                     ~description:
                                       "The selected text passage (the \
                                        annotation target)"
                                     ~type_:[ String ] () );
                                 ( "after",
                                   Author.schema
                                     ~description:
                                       "Text appearing after the selected \
                                        passage"
                                     ~type_:[ String ] () );
                               ]
                             ~required:[ "text" ] () );
                         ( "userHint",
                           Author.schema
                             ~description:
                               "User-provided hint to supplement or replace \
                                the selected text for search and generation"
                             ~type_:[ String ] () );
                         ( "targetResource",
                           Author.schema
                             ~ref_:(Author.ref Resource_descriptor.v)
                             ~description:
                               "The resource the annotation links to, if it is \
                                a resolved reference. Dormant capability — \
                                produced/exposed but not yet consumed."
                             () );
                         ( "targetContext",
                           Author.schema
                             ~description:
                               "Context about the annotation's link target. \
                                Dormant — produced/exposed but not yet \
                                consumed."
                             ~type_:[ Object ]
                             ~properties:
                               [
                                 ("content", Author.schema ~type_:[ String ] ());
                                 ("summary", Author.schema ~type_:[ String ] ());
                               ]
                             ~required:[ "content" ] () );
                       ]
                     ~required:[ "kind"; "annotation"; "sourceResource" ]
                     ();
                   Author.schema ~description:"Whole-resource focus."
                     ~type_:[ Object ]
                     ~properties:
                       [
                         ( "kind",
                           Author.schema ~type_:[ String ]
                             ~enum:[ String_literal "resource" ]
                             () );
                         ( "resource",
                           Author.schema
                             ~ref_:(Author.ref Resource_descriptor.v)
                             ~description:
                               "The resource this context was gathered for"
                             () );
                         ("summary", Author.schema ~type_:[ String ] ());
                         ( "suggestedReferences",
                           Author.schema ~type_:[ Array ]
                             ~items:(Author.schema ~type_:[ String ] ())
                             ~max_items:most_suggestions () );
                         ( "content",
                           Author.schema
                             ~description:
                               "Resource content (included when requested)"
                             ~type_:[ Object ]
                             ~properties:
                               [
                                 ( "main",
                                   Author.schema
                                     ~description:
                                       "Content of the focal resource"
                                     ~type_:[ String ] () );
                                 ( "related",
                                   Author.schema
                                     ~description:
                                       "Map of related resource IDs to their \
                                        content"
                                     ~type_:[ Object ]
                                     ~additional_properties:
                                       (Author.schema ~type_:[ String ] ())
                                     ~max_properties:
                                       (Gather_resource_request_options
                                        .most_resources - 1)
                                     () );
                               ]
                             () );
                       ]
                     ~required:[ "kind"; "resource" ] ();
                 ]
               () );
           ( "graph",
             Author.schema
               ~ref_:(Author.ref Knowledge_graph.v)
               ~description:
                 "Knowledge graph backbone — resources AND annotations as \
                  typed nodes. The flattened views (connections, citedBy, \
                  siblings) are derived from this."
               () );
           ( "semanticContext",
             Author.schema
               ~description:
                 "Semantically similar passages from across the knowledge \
                  base, found via vector search"
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "similar",
                     Author.schema
                       ~description:
                         "Passages ranked by cosine similarity to the focal \
                          text"
                       ~type_:[ Array ]
                       ~items:
                         (Author.schema ~ref_:(Author.ref Semantic_match.v) ())
                       ~max_items:Gather_resource_request_options.most_resources
                       () );
                   ( "excludedEntityTypes",
                     Author.schema
                       ~description:
                         "Entity types excluded from this recall — a record of \
                          how `similar` was filtered (e.g. ['Question'] so \
                          answer-generation never surfaces prior questions). \
                          Absent when no exclusion was applied."
                       ~type_:[ Array ]
                       ~items:(Author.schema ~type_:[ String ] ())
                       () );
                 ]
               ~required:[ "similar" ] () );
           ( "metadata",
             Author.schema
               ~description:
                 "Context metadata about the focal anchor and its source"
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "resourceType",
                     Author.schema
                       ~description:
                         "Type of source resource (e.g., 'document', 'image', \
                          'video')"
                       ~type_:[ String ] () );
                   ( "language",
                     Author.schema
                       ~description:"BCP 47 language tag of source content"
                       ~type_:[ String ] () );
                   ( "entityTypes",
                     Author.schema
                       ~description:
                         "Entity types associated with the focal anchor"
                       ~type_:[ Array ]
                       ~items:(Author.schema ~type_:[ String ] ())
                       ~max_items:most_entity_types () );
                   ( "entityTypeFrequencies",
                     Author.schema
                       ~description:
                         "How many of the knowledge base's resources carry \
                          each of `entityTypes` (for IDF-like weighting): one \
                          no resource carries is not named. A KB-wide \
                          statistic, not a neighborhood property — kept here \
                          rather than on the graph."
                       ~type_:[ Object ]
                       ~additional_properties:
                         (Author.schema ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. ())
                       ~max_properties:most_entity_types () );
                 ]
               () );
           ( "inferredRelationshipSummary",
             Author.schema
               ~description:
                 "LLM-generated summary of the focal anchor's relationships in \
                  the knowledge graph"
               ~type_:[ String ] () );
         ]
       ~required:[ "focus"; "graph"; "metadata" ]
       ())
