open Xynolog_protocol_schema

let v =
  Author.table_schema "media-types" "registry"
    (Author.schema
       ~description:
         "definitions/tables/media_types/registry.ml: the media types a \
          knowledge base admits, and what the system can do with each."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "render",
             Author.schema ~description:"The viewers a reader mounts."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ String ] ~pattern:"^[a-z][a-z-]*$" ())
               ~min_items:1 ~unique_items:true () );
           ( "anchoring",
             Author.schema ~description:"The annotation models."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ String ] ~pattern:"^[a-z][a-z-]*$" ())
               ~min_items:1 ~unique_items:true () );
           ( "textSource",
             Author.schema ~description:"Where a type's text comes from."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ String ] ~pattern:"^[a-z][a-z-]*$" ())
               ~min_items:1 ~unique_items:true () );
           ( "extensionAliases",
             Author.schema
               ~description:
                 "Each extension another stands for, by the extension that \
                  stands for it."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema
                    ~ref_:
                      (Author.local
                         "/properties/mediaTypes/items/properties/extension")
                    ())
               () );
           ( "mediaTypes",
             Author.schema
               ~description:"One row for each member of SupportedMediaType."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "mediaType",
                          Author.schema
                            ~ref_:(Author.ref Supported_media_type.v)
                            () );
                        ( "extension",
                          Author.schema
                            ~description:"A file extension, with its dot."
                            ~type_:[ String ] ~pattern:"^\\.[a-z0-9]+$" () );
                        ( "label",
                          Author.schema ~description:"The name a person reads."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "render",
                          Author.schema
                            ~description:
                              "The viewer a reader mounts, one of `render`. It \
                               does not say that every reader can show every \
                               file of the type: one that cannot show a file \
                               says so, and offers its download."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "anchoring",
                          Author.schema
                            ~description:
                              "The annotation model, one of `anchoring`."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "textSource",
                          Author.schema
                            ~description:
                              "Where its text comes from, one of `textSource`."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ("authorable", Author.schema ~type_:[ Boolean ] ());
                        ("uploadable", Author.schema ~type_:[ Boolean ] ());
                        ("generatable", Author.schema ~type_:[ Boolean ] ());
                      ]
                    ~required:
                      [
                        "mediaType";
                        "extension";
                        "label";
                        "render";
                        "anchoring";
                        "textSource";
                        "authorable";
                        "uploadable";
                        "generatable";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:
         [
           "$comment";
           "render";
           "anchoring";
           "textSource";
           "extensionAliases";
           "mediaTypes";
         ]
       ~additional_properties:(Boolean_schema false) ())
