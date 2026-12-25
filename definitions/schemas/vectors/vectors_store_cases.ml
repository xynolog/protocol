open Xynolog_protocol_schema

let v =
  Author.table_schema "vectors" "store-cases"
    (Author.schema
       ~description:
         "definitions/tables/vectors/store_cases.ml: what the vector index \
          answers after a history of writes."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "why",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Case_table.v
                                 "/properties/cases/items/properties/why")
                            () );
                        ( "writes",
                          Author.schema
                            ~description:
                              "Done in order, on an index that holds nothing \
                               and states no stamp."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema
                                       ~description:
                                         "The resource's points become these \
                                          chunks'."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "write",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal "resourcePut";
                                                 ]
                                               () );
                                           ( "resourceId",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "chunks",
                                             Author.schema ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "index",
                                                          Author.schema
                                                            ~description:
                                                              "The chunk's \
                                                               place in the \
                                                               resource's \
                                                               text, from 0."
                                                            ~type_:[ Integer ]
                                                            ~minimum:0.
                                                            ~maximum:
                                                              9007199254740991.
                                                            () );
                                                        ( "text",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.ref_at
                                                                 Vectors_payload_cases
                                                                 .v
                                                                 "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                            () );
                                                        ( "embedding",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.ref_at
                                                                 Vectors_payload_cases
                                                                 .v
                                                                 "/properties/cases/items/oneOf/0/properties/resourceStored/properties/chunks/items/properties/embedding")
                                                            () );
                                                      ]
                                                    ~required:
                                                      [
                                                        "index";
                                                        "text";
                                                        "embedding";
                                                      ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ())
                                               () );
                                           ( "contentChecksum",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Vectors_payload_cases.v
                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/contentChecksum")
                                               () );
                                           ( "anchoredTextChecksum",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Vectors_payload_cases.v
                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/anchoredTextChecksum")
                                               () );
                                           ( "mediaType",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Vectors_payload_cases.v
                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/mediaType")
                                               () );
                                           ( "entityTypes",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Vectors_payload_cases.v
                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                               () );
                                           ( "machineRead",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Vectors_payload_cases.v
                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/machineRead")
                                               () );
                                         ]
                                       ~required:
                                         [
                                           "write";
                                           "resourceId";
                                           "chunks";
                                           "contentChecksum";
                                           "mediaType";
                                           "entityTypes";
                                         ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:"An annotation's one point."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "write",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "annotationPut";
                                                 ]
                                               () );
                                           ( "annotationId",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref Annotation_id.v)
                                               () );
                                           ( "resourceId",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "motivation",
                                             Author.schema
                                               ~ref_:(Author.ref Motivation.v)
                                               () );
                                           ( "entityTypes",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/0/properties/entityTypes")
                                               () );
                                           ( "text",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Vectors_payload_cases.v
                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                               () );
                                           ( "embedding",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/0/properties/chunks/items/properties/embedding")
                                               () );
                                           ( "machineRead",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/0/properties/machineRead")
                                               () );
                                         ]
                                       ~required:
                                         [
                                           "write";
                                           "annotationId";
                                           "resourceId";
                                           "motivation";
                                           "entityTypes";
                                           "text";
                                           "embedding";
                                         ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Sets the entity types on every point \
                                          of a resource's chunks."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "write",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "entityTypesRewritten";
                                                 ]
                                               () );
                                           ( "resourceId",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "entityTypes",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/0/properties/entityTypes")
                                               () );
                                         ]
                                       ~required:
                                         [
                                           "write"; "resourceId"; "entityTypes";
                                         ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Sets the entity types on the one \
                                          point of an annotation."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "write",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "annotationEntityTypesRewritten";
                                                 ]
                                               () );
                                           ( "annotationId",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref Annotation_id.v)
                                               () );
                                           ( "entityTypes",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/0/properties/entityTypes")
                                               () );
                                         ]
                                       ~required:
                                         [
                                           "write";
                                           "annotationId";
                                           "entityTypes";
                                         ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Takes every point of a resource's \
                                          chunks, and what was remembered of \
                                          its decline."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "write",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "resourceDeleted";
                                                 ]
                                               () );
                                           ( "resourceId",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                         ]
                                       ~required:[ "write"; "resourceId" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Takes an annotation's point."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "write",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "annotationDeleted";
                                                 ]
                                               () );
                                           ( "annotationId",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref Annotation_id.v)
                                               () );
                                         ]
                                       ~required:[ "write"; "annotationId" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Takes the point of every annotation \
                                          on a resource."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "write",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "annotationsOfResourceDeleted";
                                                 ]
                                               () );
                                           ( "resourceId",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                         ]
                                       ~required:[ "write"; "resourceId" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "A resource whose bytes gave no text: \
                                          its points are taken, and the index \
                                          remembers the decline in their \
                                          place."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "write",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "resourceDeclined";
                                                 ]
                                               () );
                                           ( "resourceId",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "contentChecksum",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/0/properties/contentChecksum")
                                               () );
                                           ( "anchoredTextChecksum",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/0/properties/anchoredTextChecksum")
                                               () );
                                           ( "mediaType",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/0/properties/mediaType")
                                               () );
                                           ( "reason",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Vectors_payload_cases.v
                                                    "/properties/cases/items/oneOf/2/properties/declineStored/properties/reason")
                                               () );
                                         ]
                                       ~required:
                                         [
                                           "write";
                                           "resourceId";
                                           "contentChecksum";
                                           "mediaType";
                                           "reason";
                                         ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Takes everything out of the index, \
                                          and has it state the stamp given."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "write",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [ String_literal "madeAnew" ]
                                               () );
                                           ( "stamp",
                                             Author.schema
                                               ~description:
                                                 "The stamp the index then \
                                                  states: what made its \
                                                  points, as whoever writes \
                                                  the index says it. The index \
                                                  keeps it whole and reads \
                                                  nothing of it."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~comment:
                                                      "A member of the stamp, \
                                                       any JSON value: the \
                                                       index reads nothing of \
                                                       it."
                                                    ())
                                               () );
                                         ]
                                       ~required:[ "write"; "stamp" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            () );
                        ( "reads",
                          Author.schema
                            ~description:
                              "Made after the writes, in order; none changes \
                               anything."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema
                                       ~description:
                                         "Searches the resources by an \
                                          embedding."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "read",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "resourcesSearched";
                                                 ]
                                               () );
                                           ( "embedding",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/0/properties/chunks/items/properties/embedding")
                                               () );
                                           ( "limit",
                                             Author.schema
                                               ~description:
                                                 "The most results answered, \
                                                  after the filter and the \
                                                  threshold. No case's is 0."
                                               ~type_:[ Integer ] ~minimum:1.
                                               ~maximum:9007199254740991. () );
                                           ( "scoreThreshold",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Vectors_payload_cases.v
                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/result/properties/score")
                                               () );
                                           ( "filter",
                                             Author.schema
                                               ~description:
                                                 "Every member must hold of a \
                                                  point it answers."
                                               ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "entityTypes",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Vectors_payload_cases
                                                            .v
                                                            "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                       () );
                                                   ( "excludeEntityTypes",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Vectors_payload_cases
                                                            .v
                                                            "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                       () );
                                                   ( "resourceId",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_id.v) () );
                                                   ( "excludeResourceId",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_id.v) () );
                                                 ]
                                               ~required:[]
                                               ~additional_properties:
                                                 (Boolean_schema false) () );
                                           ( "answers",
                                             Author.schema
                                               ~description:
                                                 "One result for each chunk \
                                                  found, best first."
                                               ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~description:
                                                      "A result of a search of \
                                                       the resources."
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "score",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.ref_at
                                                                 Vectors_payload_cases
                                                                 .v
                                                                 "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/result/properties/score")
                                                            () );
                                                        ( "resourceId",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.ref
                                                                 Resource_id.v)
                                                            () );
                                                        ( "text",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.ref_at
                                                                 Vectors_payload_cases
                                                                 .v
                                                                 "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                            () );
                                                        ( "entityTypes",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/entityTypes")
                                                            () );
                                                        ( "machineRead",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/machineRead")
                                                            () );
                                                      ]
                                                    ~required:
                                                      [
                                                        "score";
                                                        "resourceId";
                                                        "text";
                                                        "entityTypes";
                                                      ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ())
                                               () );
                                         ]
                                       ~required:
                                         [
                                           "read";
                                           "embedding";
                                           "limit";
                                           "answers";
                                         ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Searches the annotations by an \
                                          embedding."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "read",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "annotationsSearched";
                                                 ]
                                               () );
                                           ( "embedding",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/0/properties/chunks/items/properties/embedding")
                                               () );
                                           ( "limit",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/reads/items/oneOf/0/properties/limit")
                                               () );
                                           ( "scoreThreshold",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/reads/items/oneOf/0/properties/scoreThreshold")
                                               () );
                                           ( "filter",
                                             Author.schema
                                               ~description:
                                                 "Every member must hold of a \
                                                  point it answers; \
                                                  `motivation` keeps the \
                                                  annotations of that \
                                                  motivation alone."
                                               ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "motivation",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Motivation.v) () );
                                                   ( "entityTypes",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.local
                                                            "/properties/cases/items/properties/reads/items/oneOf/0/properties/filter/properties/entityTypes")
                                                       () );
                                                   ( "excludeEntityTypes",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.local
                                                            "/properties/cases/items/properties/reads/items/oneOf/0/properties/filter/properties/excludeEntityTypes")
                                                       () );
                                                   ( "resourceId",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_id.v) () );
                                                   ( "excludeResourceId",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_id.v) () );
                                                 ]
                                               ~required:[]
                                               ~additional_properties:
                                                 (Boolean_schema false) () );
                                           ( "answers",
                                             Author.schema
                                               ~description:"Best first."
                                               ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~description:
                                                      "A result of a search of \
                                                       the annotations."
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "score",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/reads/items/oneOf/0/properties/answers/items/properties/score")
                                                            () );
                                                        ( "resourceId",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.ref
                                                                 Resource_id.v)
                                                            () );
                                                        ( "annotationId",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.ref
                                                                 Annotation_id.v)
                                                            () );
                                                        ( "text",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.ref_at
                                                                 Vectors_payload_cases
                                                                 .v
                                                                 "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                            () );
                                                        ( "entityTypes",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/entityTypes")
                                                            () );
                                                        ( "machineRead",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/machineRead")
                                                            () );
                                                      ]
                                                    ~required:
                                                      [
                                                        "score";
                                                        "resourceId";
                                                        "annotationId";
                                                        "text";
                                                        "entityTypes";
                                                      ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ())
                                               () );
                                         ]
                                       ~required:
                                         [
                                           "read";
                                           "embedding";
                                           "limit";
                                           "answers";
                                         ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Searches the resources by the \
                                          vectors of one resource's chunks."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "read",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "searchedByResource";
                                                 ]
                                               () );
                                           ( "resourceId",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "limit",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/reads/items/oneOf/0/properties/limit")
                                               () );
                                           ( "scoreThreshold",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/reads/items/oneOf/0/properties/scoreThreshold")
                                               () );
                                           ( "filter",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/reads/items/oneOf/0/properties/filter")
                                               () );
                                           ( "answers",
                                             Author.schema
                                               ~description:
                                                 "One result for each resource \
                                                  found, best first, never the \
                                                  resource searched by."
                                               ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~ref_:
                                                      (Author.local
                                                         "/properties/cases/items/properties/reads/items/oneOf/0/properties/answers/items")
                                                    ())
                                               () );
                                         ]
                                       ~required:
                                         [
                                           "read";
                                           "resourceId";
                                           "limit";
                                           "answers";
                                         ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "read",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [ String_literal "counted" ]
                                               () );
                                           ( "answers",
                                             Author.schema
                                               ~description:
                                                 "The number of points in both \
                                                  collections together."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                         ]
                                       ~required:[ "read"; "answers" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "read",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal "stampsListed";
                                                 ]
                                               () );
                                           ( "answers",
                                             Author.schema
                                               ~description:
                                                 "The stamp of every resource \
                                                  that has points, by its id: \
                                                  a set."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~description:
                                                      "A resource's stamp: \
                                                       what its points carry."
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "contentChecksum",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/contentChecksum")
                                                            () );
                                                        ( "anchoredTextChecksum",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/anchoredTextChecksum")
                                                            () );
                                                        ( "mediaType",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/mediaType")
                                                            () );
                                                        ( "entityTypes",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/entityTypes")
                                                            () );
                                                        ( "machineRead",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/machineRead")
                                                            () );
                                                      ]
                                                    ~required:
                                                      [
                                                        "contentChecksum";
                                                        "mediaType";
                                                        "entityTypes";
                                                      ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ())
                                               () );
                                         ]
                                       ~required:[ "read"; "answers" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "The stamp of one resource; no \
                                          `answers` where it has no points."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "read",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [ String_literal "stampRead" ]
                                               () );
                                           ( "resourceId",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "answers",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/reads/items/oneOf/4/properties/answers/additionalProperties")
                                               () );
                                         ]
                                       ~required:[ "read"; "resourceId" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "read",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "annotationStampsListed";
                                                 ]
                                               () );
                                           ( "answers",
                                             Author.schema
                                               ~description:
                                                 "The stamp of every \
                                                  annotation that has a point, \
                                                  by its id: a set."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "resourceId",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.ref
                                                                 Resource_id.v)
                                                            () );
                                                        ( "entityTypes",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/entityTypes")
                                                            () );
                                                      ]
                                                    ~required:
                                                      [
                                                        "resourceId";
                                                        "entityTypes";
                                                      ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ())
                                               () );
                                         ]
                                       ~required:[ "read"; "answers" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "read",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "declinedListed";
                                                 ]
                                               () );
                                           ( "answers",
                                             Author.schema
                                               ~description:
                                                 "What the index remembers of \
                                                  every declined resource, by \
                                                  its id: a set."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "contentChecksum",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/contentChecksum")
                                                            () );
                                                        ( "anchoredTextChecksum",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/anchoredTextChecksum")
                                                            () );
                                                        ( "mediaType",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/0/properties/mediaType")
                                                            () );
                                                        ( "reason",
                                                          Author.schema
                                                            ~ref_:
                                                              (Author.local
                                                                 "/properties/cases/items/properties/writes/items/oneOf/7/properties/reason")
                                                            () );
                                                      ]
                                                    ~required:
                                                      [
                                                        "contentChecksum";
                                                        "mediaType";
                                                        "reason";
                                                      ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ())
                                               () );
                                         ]
                                       ~required:[ "read"; "answers" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "The stamp the index states; no \
                                          `answers` where it states none."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "read",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "indexStampRead";
                                                 ]
                                               () );
                                           ( "answers",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/properties/writes/items/oneOf/8/properties/stamp")
                                               () );
                                         ]
                                       ~required:[ "read" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            ~min_items:1 () );
                      ]
                    ~required:[ "why"; "writes"; "reads" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
