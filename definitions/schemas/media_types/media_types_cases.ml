open Xynolog_protocol_schema

let v =
  Author.table_schema "media-types" "cases"
    (Author.schema
       ~description:
         "definitions/tables/media_types/cases.ml: the rules every SDK reads \
          from the media-type registry."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cloneFormat",
             Author.schema
               ~description:"The format a clone of a resource takes."
               ~type_:[ Array ]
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
                        ( "source",
                          Author.schema
                            ~description:
                              "The source's media type as given, or null for \
                               none."
                            ~type_:[ String; Null ] () );
                        ( "format",
                          Author.schema
                            ~ref_:(Author.ref Supported_media_type.v)
                            () );
                      ]
                    ~required:[ "why"; "source"; "format" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "storageFileName",
             Author.schema
               ~description:"The name a resource's content is stored under."
               ~type_:[ Array ]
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
                        ( "name",
                          Author.schema ~description:"The resource's title."
                            ~type_:[ String ] () );
                        ( "format",
                          Author.schema
                            ~ref_:(Author.ref Supported_media_type.v)
                            () );
                        ( "fileName",
                          Author.schema
                            ~description:"The name its content is stored under."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "why"; "name"; "format"; "fileName" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "textSource",
             Author.schema
               ~description:
                 "Where the text of a resource of a format comes from."
               ~type_:[ Array ]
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
                        ( "format",
                          Author.schema
                            ~description:
                              "A format as given, with any parameters and in \
                               any case."
                            ~type_:[ String ] () );
                        ( "textSource",
                          Author.schema
                            ~description:
                              "Where the format's text comes from, as the \
                               registry names it."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ("yieldsGeometry", Author.schema ~type_:[ Boolean ] ());
                        ("derivesText", Author.schema ~type_:[ Boolean ] ());
                      ]
                    ~required:
                      [
                        "why";
                        "format";
                        "textSource";
                        "yieldsGeometry";
                        "derivesText";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "cloneFormat"; "storageFileName"; "textSource" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
