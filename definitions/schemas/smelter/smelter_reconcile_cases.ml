open Xynolog_protocol_schema

let v =
  Author.table_schema "smelter" "reconcile-cases"
    (Author.schema
       ~description:
         "definitions/tables/smelter/reconcile_cases.ml: the work a Smelter \
          plans when it starts, from what its vector index and the catalog \
          hold."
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
                        ( "index",
                          Author.schema
                            ~description:"What the vector index holds."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "resources",
                                  Author.schema
                                    ~description:
                                      "The resources the index holds points \
                                       for."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema
                                         ~description:
                                           "A resource the index holds points \
                                            for. Its checksum and media type \
                                            are absent when the points carry \
                                            none."
                                         ~type_:[ Object ]
                                         ~properties:
                                           [
                                             ( "id",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.ref Resource_id.v) ()
                                             );
                                             ( "checksum",
                                               Author.schema
                                                 ~description:
                                                   "The checksum of bytes: of \
                                                    those the points were made \
                                                    from, here."
                                                 ~type_:[ String ] ~min_length:1
                                                 () );
                                             ( "mediaType",
                                               Author.schema
                                                 ~description:
                                                   "A media type as it is \
                                                    written, with whatever \
                                                    parameters it states. It \
                                                    need not be one the \
                                                    registry lists."
                                                 ~type_:[ String ] ~min_length:1
                                                 () );
                                             ( "anchoredTextChecksum",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.local
                                                      "/properties/cases/items/properties/index/properties/resources/items/properties/checksum")
                                                 ~description:
                                                   "The checksum of the \
                                                    anchored text this was \
                                                    made from. Absent where it \
                                                    was made from none, and \
                                                    where nothing says."
                                                 () );
                                             ( "entityTypes",
                                               Author.schema
                                                 ~description:
                                                   "Entity types, each once, \
                                                    in no order."
                                                 ~type_:[ Array ]
                                                 ~items:
                                                   (Author.schema
                                                      ~type_:[ String ]
                                                      ~min_length:1 ())
                                                 ~unique_items:true () );
                                           ]
                                         ~required:[ "id"; "entityTypes" ]
                                         ~additional_properties:
                                           (Boolean_schema false) ())
                                    () );
                                ( "declined",
                                  Author.schema
                                    ~description:
                                      "The resources whose bytes gave no text."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema
                                         ~description:
                                           "A resource the index remembers \
                                            declining."
                                         ~type_:[ Object ]
                                         ~properties:
                                           [
                                             ( "id",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.ref Resource_id.v) ()
                                             );
                                             ( "checksum",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.local
                                                      "/properties/cases/items/properties/index/properties/resources/items/properties/checksum")
                                                 () );
                                             ( "mediaType",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.local
                                                      "/properties/cases/items/properties/index/properties/resources/items/properties/mediaType")
                                                 () );
                                             ( "anchoredTextChecksum",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.local
                                                      "/properties/cases/items/properties/index/properties/resources/items/properties/anchoredTextChecksum")
                                                 () );
                                           ]
                                         ~required:
                                           [ "id"; "checksum"; "mediaType" ]
                                         ~additional_properties:
                                           (Boolean_schema false) ())
                                    () );
                                ( "annotations",
                                  Author.schema
                                    ~description:
                                      "The annotations the index holds a point \
                                       for."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema
                                         ~description:
                                           "An annotation the index holds a \
                                            point for."
                                         ~type_:[ Object ]
                                         ~properties:
                                           [
                                             ( "id",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.ref Annotation_id.v)
                                                 () );
                                             ( "entityTypes",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.local
                                                      "/properties/cases/items/properties/index/properties/resources/items/properties/entityTypes")
                                                 () );
                                           ]
                                         ~required:[ "id"; "entityTypes" ]
                                         ~additional_properties:
                                           (Boolean_schema false) ())
                                    () );
                              ]
                            ~required:[ "resources"; "declined"; "annotations" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "catalog",
                          Author.schema
                            ~description:
                              "The resources of the knowledge base that are \
                               not archived."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:
                                   "A resource of the knowledge base that is \
                                    not archived. Its media type and checksum \
                                    are its display's, and absent where the \
                                    catalog states none."
                                 ~type_:[ Object ]
                                 ~properties:
                                   [
                                     ( "id",
                                       Author.schema
                                         ~ref_:(Author.ref Resource_id.v) () );
                                     ( "mediaType",
                                       Author.schema
                                         ~ref_:
                                           (Author.local
                                              "/properties/cases/items/properties/index/properties/resources/items/properties/mediaType")
                                         () );
                                     ( "checksum",
                                       Author.schema
                                         ~ref_:
                                           (Author.local
                                              "/properties/cases/items/properties/index/properties/resources/items/properties/checksum")
                                         () );
                                     ( "anchoredText",
                                       Author.schema
                                         ~description:
                                           "The resource's anchored text, as \
                                            its descriptor states it. Absent \
                                            where it has none."
                                         ~type_:[ Object ]
                                         ~properties:
                                           [
                                             ( "checksum",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.local
                                                      "/properties/cases/items/properties/index/properties/resources/items/properties/checksum")
                                                 () );
                                             ( "contentChecksum",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.local
                                                      "/properties/cases/items/properties/index/properties/resources/items/properties/checksum")
                                                 ~description:
                                                   "The checksum of the bytes \
                                                    it was read from."
                                                 () );
                                           ]
                                         ~required:
                                           [ "checksum"; "contentChecksum" ]
                                         ~additional_properties:
                                           (Boolean_schema false) () );
                                     ( "entityTypes",
                                       Author.schema
                                         ~ref_:
                                           (Author.local
                                              "/properties/cases/items/properties/index/properties/resources/items/properties/entityTypes")
                                         () );
                                     ( "annotations",
                                       Author.schema ~type_:[ Array ]
                                         ~items:
                                           (Author.schema
                                              ~description:
                                                "An annotation, with the \
                                                 entity types its body states."
                                              ~type_:[ Object ]
                                              ~properties:
                                                [
                                                  ( "id",
                                                    Author.schema
                                                      ~ref_:
                                                        (Author.ref
                                                           Annotation_id.v)
                                                      () );
                                                  ( "quote",
                                                    Author.schema
                                                      ~description:
                                                        "The text its target \
                                                         quotes: the empty \
                                                         string when it quotes \
                                                         none."
                                                      ~type_:[ String ] () );
                                                  ( "entityTypes",
                                                    Author.schema
                                                      ~ref_:
                                                        (Author.local
                                                           "/properties/cases/items/properties/index/properties/resources/items/properties/entityTypes")
                                                      () );
                                                ]
                                              ~required:
                                                [ "id"; "quote"; "entityTypes" ]
                                              ~additional_properties:
                                                (Boolean_schema false) ())
                                         () );
                                   ]
                                 ~required:
                                   [ "id"; "entityTypes"; "annotations" ]
                                 ~additional_properties:(Boolean_schema false)
                                 ())
                            () );
                        ( "work",
                          Author.schema
                            ~description:
                              "What is planned, each item told apart by its \
                               kind."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema
                                       ~description:
                                         "Index the resource's text in place \
                                          of whatever points it has: where it \
                                          is derived, from the anchored text \
                                          it has, or from one derived and \
                                          added first."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "kind",
                                             Author.schema ~type_:[ String ]
                                               ~enum:[ String_literal "embed" ]
                                               () );
                                           ( "resource",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                         ]
                                       ~required:[ "kind"; "resource" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Rewrite the entity types the \
                                          resource's points carry."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "kind",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [ String_literal "restamp" ]
                                               () );
                                           ( "resource",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                         ]
                                       ~required:[ "kind"; "resource" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Take out the resource's points and \
                                          what is remembered of its decline."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "kind",
                                             Author.schema ~type_:[ String ]
                                               ~enum:[ String_literal "purge" ]
                                               () );
                                           ( "resource",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                         ]
                                       ~required:[ "kind"; "resource" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Give the annotation a point: it \
                                          quotes text and has none. `resource` \
                                          is the one it is on."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "kind",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "embed-annotation";
                                                 ]
                                               () );
                                           ( "annotation",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref Annotation_id.v)
                                               () );
                                           ( "resource",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                         ]
                                       ~required:
                                         [ "kind"; "annotation"; "resource" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Take out the annotation's point."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "kind",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "purge-annotation";
                                                 ]
                                               () );
                                           ( "annotation",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref Annotation_id.v)
                                               () );
                                         ]
                                       ~required:[ "kind"; "annotation" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema
                                       ~description:
                                         "Rewrite the entity types the \
                                          annotation's point carries. \
                                          `resource` is the one it is on."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "kind",
                                             Author.schema ~type_:[ String ]
                                               ~enum:
                                                 [
                                                   String_literal
                                                     "restamp-annotation";
                                                 ]
                                               () );
                                           ( "annotation",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref Annotation_id.v)
                                               () );
                                           ( "resource",
                                             Author.schema
                                               ~ref_:(Author.ref Resource_id.v)
                                               () );
                                         ]
                                       ~required:
                                         [ "kind"; "annotation"; "resource" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            () );
                      ]
                    ~required:[ "why"; "index"; "catalog"; "work" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
