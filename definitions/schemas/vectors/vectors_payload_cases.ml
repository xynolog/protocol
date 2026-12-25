open Xynolog_protocol_schema

let v =
  Author.table_schema "vectors" "payload-cases"
    (Author.schema
       ~description:
         "definitions/tables/vectors/payload_cases.ml: what a point of the \
          vector index is, as every implementation of the index writes it and \
          reads it."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "collections",
             Author.schema
               ~description:
                 "Each of a knowledge base's three collections, under the word \
                  that names it, as Qdrant is asked to make it."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "resources",
                     Author.schema
                       ~description:
                         "A collection that is searched, as Qdrant is asked to \
                          make it: as wide as the embedding model's vectors, \
                          which no number here states."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "distance",
                             Author.schema
                               ~description:
                                 "The distance its vectors are compared by, in \
                                  Qdrant's word: the cosine of the angle \
                                  between them."
                               ~type_:[ String ]
                               ~enum:[ String_literal "Cosine" ]
                               () );
                           ( "indexes",
                             Author.schema
                               ~description:
                                 "The payload members Qdrant is asked to \
                                  index, and as what, in Qdrant's word."
                               ~type_:[ Object ]
                               ~additional_properties:
                                 (Author.schema ~type_:[ String ] ~min_length:1
                                    ())
                               () );
                         ]
                       ~required:[ "distance"; "indexes" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "annotations",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/collections/properties/resources")
                       () );
                   ( "declined",
                     Author.schema
                       ~description:
                         "The declined, never searched, as Qdrant is asked to \
                          make it."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "distance",
                             Author.schema
                               ~description:
                                 "The dot product, since a vector of 0 has no \
                                  length to keep."
                               ~type_:[ String ] ~enum:[ String_literal "Dot" ]
                               () );
                           ( "size",
                             Author.schema
                               ~description:
                                 "How wide its vectors are: one number, 0, \
                                  which says nothing."
                               ~type_:[ Integer ] ~enum:[ Int_literal 1 ]
                               ~minimum:0. ~maximum:9007199254740991. () );
                           ( "indexes",
                             Author.schema
                               ~ref_:
                                 (Author.local
                                    "/properties/collections/properties/resources/properties/indexes")
                               () );
                         ]
                       ~required:[ "distance"; "size"; "indexes" ]
                       ~additional_properties:(Boolean_schema false) () );
                 ]
               ~required:[ "resources"; "annotations"; "declined" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"ResourceStored" ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "resourceStored",
                                Author.schema
                                  ~description:
                                    "A resource's chunks stored, and the \
                                     points they become."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "resourceId",
                                        Author.schema
                                          ~ref_:(Author.ref Resource_id.v) () );
                                      ( "chunks",
                                        Author.schema
                                          ~description:
                                            "The chunks the resource's text \
                                             was cut into."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "index",
                                                     Author.schema
                                                       ~description:
                                                         "The chunk's place \
                                                          among the resource's \
                                                          chunks, from 0."
                                                       ~type_:[ Integer ]
                                                       ~minimum:0.
                                                       ~maximum:
                                                         9007199254740991.
                                                       () );
                                                   ( "text",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.local
                                                            "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                       () );
                                                   ( "embedding",
                                                     Author.schema
                                                       ~description:
                                                         "The vector a model \
                                                          made of the text."
                                                       ~type_:[ Array ]
                                                       ~items:
                                                         (Author.schema
                                                            ~type_:[ Number ] ())
                                                       ~min_items:1 () );
                                                 ]
                                               ~required:
                                                 [
                                                   "index"; "text"; "embedding";
                                                 ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                      ( "contentChecksum",
                                        Author.schema
                                          ~description:
                                            "The checksum of the bytes the \
                                             text came from, as it is given."
                                          ~type_:[ String ] ~min_length:1 () );
                                      ( "anchoredTextChecksum",
                                        Author.schema
                                          ~description:
                                            "The checksum of the resource's \
                                             anchored text, as it is given: \
                                             the one this was made from. \
                                             Absent where the resource's text \
                                             is its bytes decoded."
                                          ~type_:[ String ] ~min_length:1 () );
                                      ( "mediaType",
                                        Author.schema
                                          ~description:
                                            "The media type the bytes were \
                                             read as, with whatever parameters \
                                             it states, as it is given."
                                          ~type_:[ String ] ~min_length:1 () );
                                      ( "entityTypes",
                                        Author.schema
                                          ~description:
                                            "The entity types, in the order \
                                             given."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ]
                                               ~min_length:1 ())
                                          () );
                                      ( "machineRead",
                                        Author.schema
                                          ~description:
                                            "Whether the caller says the text \
                                             was read from pixels."
                                          ~type_:[ Boolean ] () );
                                      ( "points",
                                        Author.schema
                                          ~description:
                                            "The points the chunks become, in \
                                             the chunks' order."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "qdrantId",
                                                     Author.schema
                                                       ~description:
                                                         "The id Qdrant keys \
                                                          the point by: the \
                                                          MD5 of its key, in a \
                                                          UUID's groups."
                                                       ~type_:[ String ]
                                                       ~pattern:
                                                         "^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
                                                       () );
                                                   ( "payload",
                                                     Author.schema
                                                       ~description:
                                                         "A point of the \
                                                          resources' payload, \
                                                          whole."
                                                       ~type_:[ Object ]
                                                       ~properties:
                                                         [
                                                           ( "resourceId",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.ref
                                                                    Resource_id
                                                                    .v) () );
                                                           ( "chunkIndex",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.local
                                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/chunks/items/properties/index")
                                                               () );
                                                           ( "text",
                                                             Author.schema
                                                               ~description:
                                                                 "The text, \
                                                                  carried and \
                                                                  never \
                                                                  counted."
                                                               ~type_:[ String ]
                                                               () );
                                                           ( "contentChecksum",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.local
                                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/contentChecksum")
                                                               () );
                                                           ( "anchoredTextChecksum",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.local
                                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/anchoredTextChecksum")
                                                               () );
                                                           ( "mediaType",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.local
                                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/mediaType")
                                                               () );
                                                           ( "entityTypes",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.local
                                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                               () );
                                                           ( "machineRead",
                                                             Author.schema
                                                               ~description:
                                                                 "Present, and \
                                                                  true, where \
                                                                  the point's \
                                                                  text was \
                                                                  read from \
                                                                  pixels: \
                                                                  never false."
                                                               ~type_:
                                                                 [ Boolean ]
                                                               ~enum:
                                                                 [
                                                                   Bool_literal
                                                                     true;
                                                                 ] () );
                                                         ]
                                                       ~required:
                                                         [
                                                           "resourceId";
                                                           "chunkIndex";
                                                           "text";
                                                           "contentChecksum";
                                                           "mediaType";
                                                           "entityTypes";
                                                         ]
                                                       ~additional_properties:
                                                         (Boolean_schema false)
                                                       () );
                                                   ( "result",
                                                     Author.schema
                                                       ~description:
                                                         "What a search by the \
                                                          point's own \
                                                          embedding answers of \
                                                          it."
                                                       ~type_:[ Object ]
                                                       ~properties:
                                                         [
                                                           ( "score",
                                                             Author.schema
                                                               ~description:
                                                                 "The cosine \
                                                                  of the angle \
                                                                  between the \
                                                                  two vectors, \
                                                                  to six \
                                                                  decimal \
                                                                  places."
                                                               ~type_:[ Number ]
                                                               ~minimum:(-1.)
                                                               ~maximum:1. () );
                                                           ( "resourceId",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.ref
                                                                    Resource_id
                                                                    .v) () );
                                                           ( "text",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.local
                                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                               () );
                                                           ( "entityTypes",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.local
                                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                               () );
                                                           ( "machineRead",
                                                             Author.schema
                                                               ~ref_:
                                                                 (Author.local
                                                                    "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/machineRead")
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
                                                         (Boolean_schema false)
                                                       () );
                                                 ]
                                               ~required:
                                                 [
                                                   "qdrantId";
                                                   "payload";
                                                   "result";
                                                 ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                      ( "stamp",
                                        Author.schema
                                          ~description:
                                            "What the resource's points then \
                                             say of it as a whole."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "contentChecksum",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/contentChecksum")
                                                  () );
                                              ( "anchoredTextChecksum",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/anchoredTextChecksum")
                                                  () );
                                              ( "mediaType",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/mediaType")
                                                  () );
                                              ( "entityTypes",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                  () );
                                              ( "machineRead",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/machineRead")
                                                  () );
                                            ]
                                          ~required:
                                            [
                                              "contentChecksum";
                                              "mediaType";
                                              "entityTypes";
                                            ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                    ]
                                  ~required:
                                    [
                                      "resourceId";
                                      "chunks";
                                      "contentChecksum";
                                      "mediaType";
                                      "entityTypes";
                                      "points";
                                      "stamp";
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "why"; "resourceStored" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"AnnotationStored"
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "annotationStored",
                                Author.schema
                                  ~description:
                                    "An annotation stored, and the point it \
                                     becomes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "annotationId",
                                        Author.schema
                                          ~ref_:(Author.ref Annotation_id.v)
                                          () );
                                      ( "resourceId",
                                        Author.schema
                                          ~ref_:(Author.ref Resource_id.v) () );
                                      ( "motivation",
                                        Author.schema
                                          ~ref_:(Author.ref Motivation.v) () );
                                      ( "entityTypes",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                          () );
                                      ( "text",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                          () );
                                      ( "embedding",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/chunks/items/properties/embedding")
                                          () );
                                      ( "machineRead",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/machineRead")
                                          () );
                                      ( "point",
                                        Author.schema
                                          ~description:
                                            "The one point the annotation \
                                             becomes."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "qdrantId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/qdrantId")
                                                  () );
                                              ( "payload",
                                                Author.schema
                                                  ~description:
                                                    "A point of the \
                                                     annotations' payload, \
                                                     whole."
                                                  ~type_:[ Object ]
                                                  ~properties:
                                                    [
                                                      ( "annotationId",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.ref
                                                               Annotation_id.v)
                                                          () );
                                                      ( "resourceId",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.ref
                                                               Resource_id.v) ()
                                                      );
                                                      ( "motivation",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.ref
                                                               Motivation.v) ()
                                                      );
                                                      ( "entityTypes",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                          () );
                                                      ( "text",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                          () );
                                                      ( "machineRead",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/machineRead")
                                                          () );
                                                    ]
                                                  ~required:
                                                    [
                                                      "annotationId";
                                                      "resourceId";
                                                      "motivation";
                                                      "entityTypes";
                                                      "text";
                                                    ]
                                                  ~additional_properties:
                                                    (Boolean_schema false) () );
                                              ( "result",
                                                Author.schema ~type_:[ Object ]
                                                  ~properties:
                                                    [
                                                      ( "score",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/result/properties/score")
                                                          () );
                                                      ( "resourceId",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.ref
                                                               Resource_id.v) ()
                                                      );
                                                      ( "annotationId",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.ref
                                                               Annotation_id.v)
                                                          () );
                                                      ( "text",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                          () );
                                                      ( "entityTypes",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                          () );
                                                      ( "machineRead",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/machineRead")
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
                                                    (Boolean_schema false) () );
                                            ]
                                          ~required:
                                            [ "qdrantId"; "payload"; "result" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                    ]
                                  ~required:
                                    [
                                      "annotationId";
                                      "resourceId";
                                      "motivation";
                                      "entityTypes";
                                      "text";
                                      "embedding";
                                      "point";
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "why"; "annotationStored" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"DeclineStored" ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "declineStored",
                                Author.schema
                                  ~description:
                                    "A declined resource remembered, and the \
                                     point it becomes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "resourceId",
                                        Author.schema
                                          ~ref_:(Author.ref Resource_id.v) () );
                                      ( "contentChecksum",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/contentChecksum")
                                          () );
                                      ( "anchoredTextChecksum",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/anchoredTextChecksum")
                                          () );
                                      ( "mediaType",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/mediaType")
                                          () );
                                      ( "reason",
                                        Author.schema
                                          ~description:
                                            "Why the bytes gave no text, as it \
                                             is given."
                                          ~type_:[ String ] ~min_length:1 () );
                                      ( "point",
                                        Author.schema
                                          ~description:
                                            "The one point of the declined it \
                                             becomes; nothing searches it."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "qdrantId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/qdrantId")
                                                  () );
                                              ( "payload",
                                                Author.schema
                                                  ~description:
                                                    "A point of the declined's \
                                                     payload, whole."
                                                  ~type_:[ Object ]
                                                  ~properties:
                                                    [
                                                      ( "resourceId",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.ref
                                                               Resource_id.v) ()
                                                      );
                                                      ( "contentChecksum",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/contentChecksum")
                                                          () );
                                                      ( "anchoredTextChecksum",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/anchoredTextChecksum")
                                                          () );
                                                      ( "mediaType",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/mediaType")
                                                          () );
                                                      ( "reason",
                                                        Author.schema
                                                          ~ref_:
                                                            (Author.local
                                                               "/properties/cases/items/oneOf/2/properties/declineStored/properties/reason")
                                                          () );
                                                    ]
                                                  ~required:
                                                    [
                                                      "resourceId";
                                                      "contentChecksum";
                                                      "mediaType";
                                                      "reason";
                                                    ]
                                                  ~additional_properties:
                                                    (Boolean_schema false) () );
                                            ]
                                          ~required:[ "qdrantId"; "payload" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                    ]
                                  ~required:
                                    [
                                      "resourceId";
                                      "contentChecksum";
                                      "mediaType";
                                      "reason";
                                      "point";
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "why"; "declineStored" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"StampRead" ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "stampRead",
                                Author.schema
                                  ~description:
                                    "A point's payload, and the stamp read \
                                     from it."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "payload",
                                        Author.schema
                                          ~description:
                                            "A point's payload, which may name \
                                             no resource."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "resourceId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Resource_id.v)
                                                  () );
                                              ( "chunkIndex",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/chunks/items/properties/index")
                                                  () );
                                              ( "text",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                  () );
                                              ( "contentChecksum",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/contentChecksum")
                                                  () );
                                              ( "anchoredTextChecksum",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/anchoredTextChecksum")
                                                  () );
                                              ( "mediaType",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/mediaType")
                                                  () );
                                              ( "entityTypes",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                  () );
                                              ( "machineRead",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/machineRead")
                                                  () );
                                            ]
                                          ~required:[ "chunkIndex"; "text" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                      ( "stamp",
                                        Author.schema
                                          ~description:
                                            "The stamp read from it. A payload \
                                             that names no resource has none."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "contentChecksum",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/contentChecksum")
                                                  () );
                                              ( "anchoredTextChecksum",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/anchoredTextChecksum")
                                                  () );
                                              ( "mediaType",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/mediaType")
                                                  () );
                                              ( "entityTypes",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                  () );
                                              ( "machineRead",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/machineRead")
                                                  () );
                                            ]
                                          ~required:[ "entityTypes" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                    ]
                                  ~required:[ "payload" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "why"; "stampRead" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"AnnotationStampRead"
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "annotationStampRead",
                                Author.schema
                                  ~description:
                                    "The payload of a point of the \
                                     annotations, and the stamp read from it."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "payload",
                                        Author.schema
                                          ~description:
                                            "The payload of a point of the \
                                             annotations, which may name no \
                                             annotation or no resource."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "annotationId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Annotation_id.v)
                                                  () );
                                              ( "resourceId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Resource_id.v)
                                                  () );
                                              ( "motivation",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Motivation.v) ()
                                              );
                                              ( "entityTypes",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                  () );
                                              ( "text",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                  () );
                                              ( "machineRead",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/machineRead")
                                                  () );
                                            ]
                                          ~required:[ "motivation"; "text" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                      ( "stamp",
                                        Author.schema
                                          ~description:
                                            "The stamp read from it: what the \
                                             point says of its annotation \
                                             without its text. A payload that \
                                             names no annotation has none."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "resourceId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Resource_id.v)
                                                  () );
                                              ( "entityTypes",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                  () );
                                            ]
                                          ~required:[ "entityTypes" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                    ]
                                  ~required:[ "payload" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "why"; "annotationStampRead" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"ResultRead" ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "resultRead",
                                Author.schema
                                  ~description:
                                    "A point's payload and the score a search \
                                     gave it, and the result read from them."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "collection",
                                        Author.schema
                                          ~description:
                                            "The word of the collection the \
                                             point is in."
                                          ~type_:[ String ]
                                          ~enum:
                                            [
                                              String_literal "resources";
                                              String_literal "annotations";
                                            ]
                                          () );
                                      ( "payload",
                                        Author.schema
                                          ~description:"The point's payload."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "resourceId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Resource_id.v)
                                                  () );
                                              ( "chunkIndex",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/chunks/items/properties/index")
                                                  () );
                                              ( "text",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                  () );
                                              ( "contentChecksum",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/contentChecksum")
                                                  () );
                                              ( "anchoredTextChecksum",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/anchoredTextChecksum")
                                                  () );
                                              ( "mediaType",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/mediaType")
                                                  () );
                                              ( "entityTypes",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                  () );
                                              ( "annotationId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Annotation_id.v)
                                                  () );
                                              ( "motivation",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Motivation.v) ()
                                              );
                                              ( "machineRead",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/machineRead")
                                                  () );
                                            ]
                                          ~required:
                                            [
                                              "resourceId";
                                              "text";
                                              "entityTypes";
                                            ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                      ( "score",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/result/properties/score")
                                          () );
                                      ( "result",
                                        Author.schema
                                          ~description:
                                            "The result read from them."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "score",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/result/properties/score")
                                                  () );
                                              ( "resourceId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Resource_id.v)
                                                  () );
                                              ( "text",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/text")
                                                  () );
                                              ( "entityTypes",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/entityTypes")
                                                  () );
                                              ( "annotationId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Annotation_id.v)
                                                  () );
                                              ( "machineRead",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/oneOf/0/properties/resourceStored/properties/points/items/properties/payload/properties/machineRead")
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
                                            (Boolean_schema false) () );
                                    ]
                                  ~required:
                                    [
                                      "collection"; "payload"; "score"; "result";
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "why"; "resultRead" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"CollectionsNamed"
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "collectionsNamed",
                                Author.schema
                                  ~description:
                                    "A knowledge base's DID, and the names of \
                                     its collections."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "kb",
                                        Author.schema
                                          ~ref_:(Author.ref Kb_did.v) () );
                                      ( "names",
                                        Author.schema
                                          ~description:
                                            "Its collections' names, under \
                                             their words: the SHA-256 of the \
                                             DID's UTF-8 bytes, in lower-case \
                                             hexadecimal, a hyphen and the \
                                             word."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "resources",
                                                Author.schema ~type_:[ String ]
                                                  ~pattern:
                                                    "^[0-9a-f]{64}-resources$"
                                                  () );
                                              ( "annotations",
                                                Author.schema ~type_:[ String ]
                                                  ~pattern:
                                                    "^[0-9a-f]{64}-annotations$"
                                                  () );
                                              ( "declined",
                                                Author.schema ~type_:[ String ]
                                                  ~pattern:
                                                    "^[0-9a-f]{64}-declined$"
                                                  () );
                                            ]
                                          ~required:
                                            [
                                              "resources";
                                              "annotations";
                                              "declined";
                                            ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                    ]
                                  ~required:[ "kb"; "names" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "why"; "collectionsNamed" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "collections"; "cases" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
