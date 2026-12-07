open Xynolog_protocol_schema

let v =
  Author.table_schema "session" "cache-cases"
    (Author.schema
       ~description:
         "definitions/tables/session/cache_cases.ml: what a client keeps of \
          its queries and of its stream in a SessionStorage, and what it keeps \
          of what another client wrote there."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema
                          ~description:"A load of `resource`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "resource" ]
                                  () );
                              ( "stored",
                                Author.schema
                                  ~comment:
                                    "The document kept under the query's key, \
                                     as definitions/tables/session/stored.ml's \
                                     `cacheDocument` would have it or as no \
                                     such document: JSON, as it is given."
                                  () );
                              ( "storedText",
                                Author.schema
                                  ~description:
                                    "The text kept under the query's key, as \
                                     it is. Absent when the row gives \
                                     `stored`."
                                  ~type_:[ String ] () );
                              ( "kept",
                                Author.schema
                                  ~description:
                                    "Every entry the load keeps, compared as a \
                                     map."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref
                                                    Resource_descriptor.v)
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                            ]
                          ~required:[ "name"; "query"; "kept" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A load of `annotations`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "annotations" ]
                                  () );
                              ( "stored",
                                Author.schema
                                  ~comment:
                                    "The document kept under the query's key, \
                                     as definitions/tables/session/stored.ml's \
                                     `cacheDocument` would have it or as no \
                                     such document: JSON, as it is given."
                                  () );
                              ( "storedText",
                                Author.schema
                                  ~description:
                                    "The text kept under the query's key, as \
                                     it is. Absent when the row gives \
                                     `stored`."
                                  ~type_:[ String ] () );
                              ( "kept",
                                Author.schema
                                  ~description:
                                    "Every entry the load keeps, compared as a \
                                     map."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref
                                                    Get_annotations_response.v)
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                            ]
                          ~required:[ "name"; "query"; "kept" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A load of `annotation`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "annotation" ]
                                  () );
                              ( "stored",
                                Author.schema
                                  ~comment:
                                    "The document kept under the query's key, \
                                     as definitions/tables/session/stored.ml's \
                                     `cacheDocument` would have it or as no \
                                     such document: JSON, as it is given."
                                  () );
                              ( "storedText",
                                Author.schema
                                  ~description:
                                    "The text kept under the query's key, as \
                                     it is. Absent when the row gives \
                                     `stored`."
                                  ~type_:[ String ] () );
                              ( "kept",
                                Author.schema
                                  ~description:
                                    "Every entry the load keeps, compared as a \
                                     map."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref Annotation_id.v)
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:(Author.ref Annotation.v)
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                            ]
                          ~required:[ "name"; "query"; "kept" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A load of `entityTypes`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "entityTypes" ]
                                  () );
                              ( "stored",
                                Author.schema
                                  ~comment:
                                    "The document kept under the query's key, \
                                     as definitions/tables/session/stored.ml's \
                                     `cacheDocument` would have it or as no \
                                     such document: JSON, as it is given."
                                  () );
                              ( "storedText",
                                Author.schema
                                  ~description:
                                    "The text kept under the query's key, as \
                                     it is. Absent when the row gives \
                                     `stored`."
                                  ~type_:[ String ] () );
                              ( "kept",
                                Author.schema
                                  ~description:
                                    "Every entry the load keeps, compared as a \
                                     map."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~description:
                                                 "definitions/tables/session/stored.ml's \
                                                  `wholeKey`."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Get_entity_types_response.v
                                                    "/properties/entityTypes")
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                            ]
                          ~required:[ "name"; "query"; "kept" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A load of `tagSchemas`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "tagSchemas" ]
                                  () );
                              ( "stored",
                                Author.schema
                                  ~comment:
                                    "The document kept under the query's key, \
                                     as definitions/tables/session/stored.ml's \
                                     `cacheDocument` would have it or as no \
                                     such document: JSON, as it is given."
                                  () );
                              ( "storedText",
                                Author.schema
                                  ~description:
                                    "The text kept under the query's key, as \
                                     it is. Absent when the row gives \
                                     `stored`."
                                  ~type_:[ String ] () );
                              ( "kept",
                                Author.schema
                                  ~description:
                                    "Every entry the load keeps, compared as a \
                                     map."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~description:
                                                 "definitions/tables/session/stored.ml's \
                                                  `wholeKey`."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Get_tag_schemas_response.v
                                                    "/properties/tagSchemas")
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                            ]
                          ~required:[ "name"; "query"; "kept" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
           ( "writes",
             Author.schema ~description:"Saves." ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema
                          ~description:"A save of `resource`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "resource" ]
                                  () );
                              ( "held",
                                Author.schema
                                  ~description:
                                    "What the query's cache holds once its \
                                     answers came."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref
                                                    Resource_descriptor.v)
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "written",
                                Author.schema
                                  ~description:"The document the save writes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "version",
                                        Author.schema
                                          ~description:
                                            "The document's version, \
                                             definitions/tables/session/stored.ml's \
                                             `cacheDocument`'s."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                      ( "entries",
                                        Author.schema
                                          ~description:
                                            "The document's entries, each \
                                             without its stamp, compared as a \
                                             map."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "key",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_id.v) () );
                                                   ( "value",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_descriptor
                                                            .v)
                                                       () );
                                                 ]
                                               ~required:[ "key"; "value" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:[ "version"; "entries" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "name"; "query"; "held"; "written" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A save of `annotations`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "annotations" ]
                                  () );
                              ( "held",
                                Author.schema
                                  ~description:
                                    "What the query's cache holds once its \
                                     answers came."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref
                                                    Get_annotations_response.v)
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "written",
                                Author.schema
                                  ~description:"The document the save writes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "version",
                                        Author.schema
                                          ~description:
                                            "The document's version, \
                                             definitions/tables/session/stored.ml's \
                                             `cacheDocument`'s."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                      ( "entries",
                                        Author.schema
                                          ~description:
                                            "The document's entries, each \
                                             without its stamp, compared as a \
                                             map."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "key",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_id.v) () );
                                                   ( "value",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Get_annotations_response
                                                            .v)
                                                       () );
                                                 ]
                                               ~required:[ "key"; "value" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:[ "version"; "entries" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "name"; "query"; "held"; "written" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A save of `annotation`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "annotation" ]
                                  () );
                              ( "held",
                                Author.schema
                                  ~description:
                                    "What the query's cache holds once its \
                                     answers came."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref Annotation_id.v)
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:(Author.ref Annotation.v)
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "written",
                                Author.schema
                                  ~description:"The document the save writes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "version",
                                        Author.schema
                                          ~description:
                                            "The document's version, \
                                             definitions/tables/session/stored.ml's \
                                             `cacheDocument`'s."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                      ( "entries",
                                        Author.schema
                                          ~description:
                                            "The document's entries, each \
                                             without its stamp, compared as a \
                                             map."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "key",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Annotation_id.v)
                                                       () );
                                                   ( "value",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Annotation.v) () );
                                                 ]
                                               ~required:[ "key"; "value" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:[ "version"; "entries" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "name"; "query"; "held"; "written" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A save of `entityTypes`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "entityTypes" ]
                                  () );
                              ( "held",
                                Author.schema
                                  ~description:
                                    "What the query's cache holds once its \
                                     answers came."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~description:
                                                 "definitions/tables/session/stored.ml's \
                                                  `wholeKey`."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Get_entity_types_response.v
                                                    "/properties/entityTypes")
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "written",
                                Author.schema
                                  ~description:"The document the save writes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "version",
                                        Author.schema
                                          ~description:
                                            "The document's version, \
                                             definitions/tables/session/stored.ml's \
                                             `cacheDocument`'s."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                      ( "entries",
                                        Author.schema
                                          ~description:
                                            "The document's entries, each \
                                             without its stamp, compared as a \
                                             map."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "key",
                                                     Author.schema
                                                       ~description:
                                                         "definitions/tables/session/stored.ml's \
                                                          `wholeKey`."
                                                       ~type_:[ String ]
                                                       ~min_length:1 () );
                                                   ( "value",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Get_entity_types_response
                                                            .v
                                                            "/properties/entityTypes")
                                                       () );
                                                 ]
                                               ~required:[ "key"; "value" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:[ "version"; "entries" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "name"; "query"; "held"; "written" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A save of `tagSchemas`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "tagSchemas" ]
                                  () );
                              ( "held",
                                Author.schema
                                  ~description:
                                    "What the query's cache holds once its \
                                     answers came."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~description:
                                                 "definitions/tables/session/stored.ml's \
                                                  `wholeKey`."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Get_tag_schemas_response.v
                                                    "/properties/tagSchemas")
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "written",
                                Author.schema
                                  ~description:"The document the save writes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "version",
                                        Author.schema
                                          ~description:
                                            "The document's version, \
                                             definitions/tables/session/stored.ml's \
                                             `cacheDocument`'s."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                      ( "entries",
                                        Author.schema
                                          ~description:
                                            "The document's entries, each \
                                             without its stamp, compared as a \
                                             map."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "key",
                                                     Author.schema
                                                       ~description:
                                                         "definitions/tables/session/stored.ml's \
                                                          `wholeKey`."
                                                       ~type_:[ String ]
                                                       ~min_length:1 () );
                                                   ( "value",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Get_tag_schemas_response
                                                            .v
                                                            "/properties/tagSchemas")
                                                       () );
                                                 ]
                                               ~required:[ "key"; "value" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:[ "version"; "entries" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "name"; "query"; "held"; "written" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
           ( "refusedWrites",
             Author.schema
               ~description:
                 "Saves over a storage that refuses the first write of the \
                  query's document."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema
                          ~description:"A save of `resource`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "resource" ]
                                  () );
                              ( "held",
                                Author.schema
                                  ~description:
                                    "What the query's cache holds once its \
                                     answers came."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref
                                                    Resource_descriptor.v)
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "written",
                                Author.schema
                                  ~description:"The document the save writes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "version",
                                        Author.schema
                                          ~description:
                                            "The document's version, \
                                             definitions/tables/session/stored.ml's \
                                             `cacheDocument`'s."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                      ( "entries",
                                        Author.schema
                                          ~description:
                                            "The document's entries, each \
                                             without its stamp, compared as a \
                                             map."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "key",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_id.v) () );
                                                   ( "value",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_descriptor
                                                            .v)
                                                       () );
                                                 ]
                                               ~required:[ "key"; "value" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:[ "version"; "entries" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "name"; "query"; "held"; "written" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A save of `annotations`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "annotations" ]
                                  () );
                              ( "held",
                                Author.schema
                                  ~description:
                                    "What the query's cache holds once its \
                                     answers came."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref
                                                    Get_annotations_response.v)
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "written",
                                Author.schema
                                  ~description:"The document the save writes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "version",
                                        Author.schema
                                          ~description:
                                            "The document's version, \
                                             definitions/tables/session/stored.ml's \
                                             `cacheDocument`'s."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                      ( "entries",
                                        Author.schema
                                          ~description:
                                            "The document's entries, each \
                                             without its stamp, compared as a \
                                             map."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "key",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_id.v) () );
                                                   ( "value",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Get_annotations_response
                                                            .v)
                                                       () );
                                                 ]
                                               ~required:[ "key"; "value" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:[ "version"; "entries" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "name"; "query"; "held"; "written" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A save of `annotation`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "annotation" ]
                                  () );
                              ( "held",
                                Author.schema
                                  ~description:
                                    "What the query's cache holds once its \
                                     answers came."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref Annotation_id.v)
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:(Author.ref Annotation.v)
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "written",
                                Author.schema
                                  ~description:"The document the save writes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "version",
                                        Author.schema
                                          ~description:
                                            "The document's version, \
                                             definitions/tables/session/stored.ml's \
                                             `cacheDocument`'s."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                      ( "entries",
                                        Author.schema
                                          ~description:
                                            "The document's entries, each \
                                             without its stamp, compared as a \
                                             map."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "key",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Annotation_id.v)
                                                       () );
                                                   ( "value",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Annotation.v) () );
                                                 ]
                                               ~required:[ "key"; "value" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:[ "version"; "entries" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "name"; "query"; "held"; "written" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A save of `entityTypes`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "entityTypes" ]
                                  () );
                              ( "held",
                                Author.schema
                                  ~description:
                                    "What the query's cache holds once its \
                                     answers came."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~description:
                                                 "definitions/tables/session/stored.ml's \
                                                  `wholeKey`."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Get_entity_types_response.v
                                                    "/properties/entityTypes")
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "written",
                                Author.schema
                                  ~description:"The document the save writes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "version",
                                        Author.schema
                                          ~description:
                                            "The document's version, \
                                             definitions/tables/session/stored.ml's \
                                             `cacheDocument`'s."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                      ( "entries",
                                        Author.schema
                                          ~description:
                                            "The document's entries, each \
                                             without its stamp, compared as a \
                                             map."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "key",
                                                     Author.schema
                                                       ~description:
                                                         "definitions/tables/session/stored.ml's \
                                                          `wholeKey`."
                                                       ~type_:[ String ]
                                                       ~min_length:1 () );
                                                   ( "value",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Get_entity_types_response
                                                            .v
                                                            "/properties/entityTypes")
                                                       () );
                                                 ]
                                               ~required:[ "key"; "value" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:[ "version"; "entries" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "name"; "query"; "held"; "written" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema
                          ~description:"A save of `tagSchemas`'s document."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "name",
                                Author.schema
                                  ~description:"What the case shows."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "query",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "tagSchemas" ]
                                  () );
                              ( "held",
                                Author.schema
                                  ~description:
                                    "What the query's cache holds once its \
                                     answers came."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "key",
                                             Author.schema
                                               ~description:
                                                 "definitions/tables/session/stored.ml's \
                                                  `wholeKey`."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "value",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Get_tag_schemas_response.v
                                                    "/properties/tagSchemas")
                                               () );
                                         ]
                                       ~required:[ "key"; "value" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "written",
                                Author.schema
                                  ~description:"The document the save writes."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "version",
                                        Author.schema
                                          ~description:
                                            "The document's version, \
                                             definitions/tables/session/stored.ml's \
                                             `cacheDocument`'s."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                      ( "entries",
                                        Author.schema
                                          ~description:
                                            "The document's entries, each \
                                             without its stamp, compared as a \
                                             map."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "key",
                                                     Author.schema
                                                       ~description:
                                                         "definitions/tables/session/stored.ml's \
                                                          `wholeKey`."
                                                       ~type_:[ String ]
                                                       ~min_length:1 () );
                                                   ( "value",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref_at
                                                            Get_tag_schemas_response
                                                            .v
                                                            "/properties/tagSchemas")
                                                       () );
                                                 ]
                                               ~required:[ "key"; "value" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:[ "version"; "entries" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:[ "name"; "query"; "held"; "written" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
           ( "places",
             Author.schema ~description:"Loads of the stream's places."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"What the case shows."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "stored",
                          Author.schema
                            ~comment:
                              "The places kept under the stream's key, as \
                               definitions/tables/session/stored.ml's \
                               `lastEventIds` would have them or as no such \
                               value: JSON, as it is given."
                            () );
                        ( "storedText",
                          Author.schema
                            ~description:
                              "The text kept under the stream's key, as it is. \
                               Absent when the row gives `stored`."
                            ~type_:[ String ] () );
                        ( "kept",
                          Author.schema
                            ~description:
                              "The places the load keeps: each scope's id, and \
                               its place."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema
                                 ~ref_:(Author.ref Persisted_event_id.v)
                                 ())
                            () );
                      ]
                    ~required:[ "name"; "kept" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "cases"; "writes"; "refusedWrites"; "places" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
