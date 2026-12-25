open Xynolog_protocol_schema

let v =
  Author.table_schema "graph" "codec-cases"
    (Author.schema
       ~description:
         "definitions/tables/graph/codec_cases.ml: what the graph holds of an \
          annotation and of a resource, as its two codecs say it."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:"A case: its why and one of five parts."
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
                              "An annotation as the record gives it, its row, \
                               and what reading the row back answers."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "annotation",
                                  Author.schema ~ref_:(Author.ref Annotation.v)
                                    () );
                                ( "properties",
                                  Author.schema
                                    ~description:
                                      "The properties of the annotation's row \
                                       that are plain strings."
                                    ~type_:[ Object ]
                                    ~properties:
                                      [
                                        ( "id",
                                          Author.schema
                                            ~ref_:(Author.ref Annotation_id.v)
                                            () );
                                        ( "resourceId",
                                          Author.schema
                                            ~ref_:(Author.ref Resource_id.v) ()
                                        );
                                        ( "type",
                                          Author.schema
                                            ~description:"The row's type."
                                            ~type_:[ String ] () );
                                        ( "motivation",
                                          Author.schema
                                            ~ref_:(Author.ref Motivation.v) ()
                                        );
                                        ( "created",
                                          Author.schema
                                            ~ref_:
                                              (Author.ref_at Annotation.v
                                                 "/properties/created")
                                            () );
                                        ( "modified",
                                          Author.schema
                                            ~ref_:
                                              (Author.ref_at Annotation.v
                                                 "/properties/modified")
                                            () );
                                        ( "exact",
                                          Author.schema
                                            ~ref_:
                                              (Author.ref_at
                                                 Text_quote_selector.v
                                                 "/properties/exact")
                                            () );
                                        ( "source",
                                          Author.schema
                                            ~ref_:(Author.ref Resource_id.v) ()
                                        );
                                      ]
                                    ~required:
                                      [
                                        "id";
                                        "resourceId";
                                        "type";
                                        "motivation";
                                        "created";
                                      ]
                                    ~additional_properties:
                                      (Boolean_schema false) () );
                                ( "json",
                                  Author.schema
                                    ~description:
                                      "The properties of the row that are \
                                       JSON, each as the value its stored \
                                       string parses to."
                                    ~type_:[ Object ]
                                    ~properties:
                                      [
                                        ( "creator",
                                          Author.schema
                                            ~ref_:(Author.ref Agent.v) () );
                                        ( "selector",
                                          Author.schema
                                            ~ref_:
                                              (Author.ref Annotation_selector.v)
                                            () );
                                        ( "generator",
                                          Author.schema
                                            ~ref_:(Author.ref Agent.v) () );
                                        ( "instrument",
                                          Author.schema
                                            ~ref_:
                                              (Author.ref_at Annotation.v
                                                 "/properties/instrument")
                                            () );
                                      ]
                                    ~required:[ "creator" ]
                                    ~additional_properties:
                                      (Boolean_schema false) () );
                                ( "tags",
                                  Author.schema
                                    ~description:
                                      "The annotation's tags, which are edges \
                                       and not properties: a set."
                                    ~type_:[ Array ]
                                    ~items:(Author.schema ~type_:[ String ] ())
                                    ~unique_items:true () );
                                ( "linksTo",
                                  Author.schema
                                    ~description:
                                      "The resource the reference edge goes \
                                       to, or null when there is none."
                                    ~any_of:
                                      [
                                        Author.schema
                                          ~ref_:(Author.ref Resource_id.v) ();
                                        Author.schema ~type_:[ Null ] ();
                                      ]
                                    () );
                                ( "holds",
                                  Author.schema ~ref_:(Author.ref Annotation.v)
                                    () );
                              ]
                            ~required:
                              [
                                "annotation";
                                "properties";
                                "json";
                                "tags";
                                "linksTo";
                                "holds";
                              ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "annotationRead",
                          Author.schema
                            ~description:
                              "A row read back: the annotation it answers, or \
                               the field whose absence refuses it."
                            ~one_of:
                              [
                                Author.schema ~title:"Read" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "properties",
                                        Author.schema
                                          ~description:
                                            "A row's properties as a store \
                                             holds them."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "id",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/annotationStored/properties/properties/properties/id")
                                                  () );
                                              ( "resourceId",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Resource_id.v)
                                                  () );
                                              ( "type",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/annotationStored/properties/properties/properties/type")
                                                  () );
                                              ( "motivation",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/annotationStored/properties/properties/properties/motivation")
                                                  () );
                                              ( "created",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/annotationStored/properties/properties/properties/created")
                                                  () );
                                              ( "modified",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/annotationStored/properties/properties/properties/modified")
                                                  () );
                                              ( "source",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/annotationStored/properties/properties/properties/source")
                                                  () );
                                              ( "exact",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/annotationStored/properties/properties/properties/exact")
                                                  () );
                                              ( "selector",
                                                Author.schema
                                                  ~description:
                                                    "The target's selector, as \
                                                     the JSON string a store \
                                                     holds."
                                                  ~type_:[ String ] () );
                                              ( "creator",
                                                Author.schema
                                                  ~description:
                                                    "Who the annotation is by, \
                                                     as the JSON string a \
                                                     store holds."
                                                  ~type_:[ String ] () );
                                              ( "generator",
                                                Author.schema
                                                  ~description:
                                                    "Who made it, as the JSON \
                                                     string a store holds."
                                                  ~type_:[ String ] () );
                                              ( "instrument",
                                                Author.schema
                                                  ~description:
                                                    "What they say they made \
                                                     it with, as the JSON \
                                                     string a store holds."
                                                  ~type_:[ String ] () );
                                            ]
                                          ~required:[ "type" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                      ( "tags",
                                        Author.schema
                                          ~description:
                                            "The row's tags, in whatever order \
                                             a store answers them."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                      ( "annotation",
                                        Author.schema
                                          ~ref_:(Author.ref Annotation.v) () );
                                    ]
                                  ~required:
                                    [ "properties"; "tags"; "annotation" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Refused" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "properties",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/properties/annotationRead/oneOf/0/properties/properties")
                                          () );
                                      ( "tags",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/properties/annotationRead/oneOf/0/properties/tags")
                                          () );
                                      ( "refused",
                                        Author.schema
                                          ~description:
                                            "The word the refusal names: the \
                                             missing field, or the resource an \
                                             update tried to move to."
                                          ~type_:[ String ] ~pattern:"^\\S+$" ()
                                      );
                                    ]
                                  ~required:[ "properties"; "tags"; "refused" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                              ]
                            () );
                        ( "annotationUpdated",
                          Author.schema
                            ~description:
                              "An annotation the graph holds, an update, and \
                               the annotation it leaves, or what refuses it."
                            ~one_of:
                              [
                                Author.schema ~title:"Updated" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "current",
                                        Author.schema
                                          ~ref_:(Author.ref Annotation.v) () );
                                      ( "updates",
                                        Author.schema
                                          ~description:"What the update states."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "body",
                                                Author.schema
                                                  ~description:
                                                    "The bodies the annotation \
                                                     then has; an empty list \
                                                     leaves it none."
                                                  ~type_:[ Array ]
                                                  ~items:
                                                    (Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Annotation_body.v)
                                                       ())
                                                  () );
                                              ( "modified",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref_at Annotation.v
                                                       "/properties/modified")
                                                  () );
                                              ( "target",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref_at Annotation.v
                                                       "/properties/target")
                                                  () );
                                              ( "id",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Annotation_id.v)
                                                  () );
                                            ]
                                          ~required:[]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                      ( "annotation",
                                        Author.schema
                                          ~ref_:(Author.ref Annotation.v) () );
                                    ]
                                  ~required:
                                    [ "current"; "updates"; "annotation" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Refused" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "current",
                                        Author.schema
                                          ~ref_:(Author.ref Annotation.v) () );
                                      ( "updates",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/properties/annotationUpdated/oneOf/0/properties/updates")
                                          () );
                                      ( "refused",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/properties/annotationRead/oneOf/1/properties/refused")
                                          () );
                                    ]
                                  ~required:[ "current"; "updates"; "refused" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                              ]
                            () );
                        ( "resourceStored",
                          Author.schema
                            ~description:
                              "A resource as the record gives it, its row, and \
                               what reading it back answers, or the field \
                               whose absence refuses it."
                            ~one_of:
                              [
                                Author.schema ~title:"Stored" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "resource",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref Resource_descriptor.v)
                                          () );
                                      ( "properties",
                                        Author.schema
                                          ~description:
                                            "The properties of the resource's \
                                             row that are not JSON."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "id",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref Resource_id.v)
                                                  () );
                                              ( "name",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref_at
                                                       Resource_descriptor.v
                                                       "/properties/name")
                                                  () );
                                              ( "entityTypes",
                                                Author.schema ~type_:[ Array ]
                                                  ~items:
                                                    (Author.schema
                                                       ~type_:[ String ] ())
                                                  () );
                                              ( "format",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref
                                                       Supported_media_type.v)
                                                  () );
                                              ( "archived",
                                                Author.schema ~type_:[ Boolean ]
                                                  () );
                                              ( "created",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref_at
                                                       Resource_descriptor.v
                                                       "/properties/dateCreated")
                                                  () );
                                              ( "contentChecksum",
                                                Author.schema ~type_:[ String ]
                                                  ~min_length:1 () );
                                              ( "storageUri",
                                                Author.schema ~type_:[ String ]
                                                  ~min_length:1 () );
                                              ( "madeAs",
                                                Author.schema
                                                  ~ref_:(Author.ref Made_as.v)
                                                  () );
                                            ]
                                          ~required:
                                            [
                                              "id";
                                              "name";
                                              "entityTypes";
                                              "format";
                                              "archived";
                                              "created";
                                              "contentChecksum";
                                            ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                      ( "json",
                                        Author.schema
                                          ~description:
                                            "The properties of the row that \
                                             are JSON, each as the value its \
                                             stored string parses to."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "creator",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.ref
                                                       One_or_more_agents.v)
                                                  () );
                                            ]
                                          ~required:[ "creator" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                      ( "holds",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref Resource_descriptor.v)
                                          () );
                                    ]
                                  ~required:
                                    [
                                      "resource"; "properties"; "json"; "holds";
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Refused" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "resource",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref Resource_descriptor.v)
                                          () );
                                      ( "refused",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/properties/annotationRead/oneOf/1/properties/refused")
                                          () );
                                    ]
                                  ~required:[ "resource"; "refused" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                              ]
                            () );
                        ( "resourceRead",
                          Author.schema
                            ~description:
                              "A row read back: the resource it answers, or \
                               the field whose absence refuses it."
                            ~one_of:
                              [
                                Author.schema ~title:"Read" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "properties",
                                        Author.schema
                                          ~description:
                                            "A row's properties as a store \
                                             holds them."
                                          ~type_:[ Object ]
                                          ~properties:
                                            [
                                              ( "id",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/resourceStored/oneOf/0/properties/properties/properties/id")
                                                  () );
                                              ( "name",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/resourceStored/oneOf/0/properties/properties/properties/name")
                                                  () );
                                              ( "entityTypes",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/resourceStored/oneOf/0/properties/properties/properties/entityTypes")
                                                  () );
                                              ( "format",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/resourceStored/oneOf/0/properties/properties/properties/format")
                                                  () );
                                              ( "archived",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/resourceStored/oneOf/0/properties/properties/properties/archived")
                                                  () );
                                              ( "created",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/resourceStored/oneOf/0/properties/properties/properties/created")
                                                  () );
                                              ( "contentChecksum",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/resourceStored/oneOf/0/properties/properties/properties/contentChecksum")
                                                  () );
                                              ( "storageUri",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/resourceStored/oneOf/0/properties/properties/properties/storageUri")
                                                  () );
                                              ( "madeAs",
                                                Author.schema
                                                  ~ref_:
                                                    (Author.local
                                                       "/properties/cases/items/properties/resourceStored/oneOf/0/properties/properties/properties/madeAs")
                                                  () );
                                              ( "creator",
                                                Author.schema
                                                  ~description:
                                                    "Who the resource is \
                                                     attributed to, as the \
                                                     JSON string a store \
                                                     holds."
                                                  ~type_:[ String ] () );
                                            ]
                                          ~required:[ "storageUri" ]
                                          ~additional_properties:
                                            (Boolean_schema false) () );
                                      ( "resource",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref Resource_descriptor.v)
                                          () );
                                    ]
                                  ~required:[ "properties"; "resource" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Refused" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "properties",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/properties/resourceRead/oneOf/0/properties/properties")
                                          () );
                                      ( "refused",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/properties/annotationRead/oneOf/1/properties/refused")
                                          () );
                                    ]
                                  ~required:[ "properties"; "refused" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                              ]
                            () );
                        ( "conversationStored",
                          Author.schema
                            ~description:
                              "A conversation as its first turn begins it, and \
                               the properties of its row."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "conversationId",
                                  Author.schema
                                    ~ref_:(Author.ref Conversation_id.v)
                                    () );
                                ( "began",
                                  Author.schema
                                    ~ref_:
                                      (Author.ref_at Conversation_summary.v
                                         "/properties/began")
                                    () );
                                ( "properties",
                                  Author.schema ~type_:[ Object ]
                                    ~properties:
                                      [
                                        ( "id",
                                          Author.schema
                                            ~ref_:(Author.ref Conversation_id.v)
                                            () );
                                        ( "created",
                                          Author.schema
                                            ~ref_:
                                              (Author.ref_at
                                                 Conversation_summary.v
                                                 "/properties/began")
                                            () );
                                      ]
                                    ~required:[ "id"; "created" ]
                                    ~additional_properties:
                                      (Boolean_schema false) () );
                              ]
                            ~required:
                              [ "conversationId"; "began"; "properties" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "turnStored",
                          Author.schema
                            ~description:
                              "A turn of a conversation, and the properties of \
                               its row."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "conversationId",
                                  Author.schema
                                    ~ref_:(Author.ref Conversation_id.v)
                                    () );
                                ( "turnId",
                                  Author.schema ~ref_:(Author.ref Turn_id.v) ()
                                );
                                ( "properties",
                                  Author.schema ~type_:[ Object ]
                                    ~properties:
                                      [
                                        ( "id",
                                          Author.schema
                                            ~description:
                                              "The conversation's id and the \
                                               turn's, joined by `/`, which \
                                               neither can hold: a turn's id \
                                               is its own in its conversation \
                                               alone."
                                            ~type_:[ String ] ~min_length:3 ()
                                        );
                                        ( "conversationId",
                                          Author.schema
                                            ~ref_:(Author.ref Conversation_id.v)
                                            () );
                                        ( "turnId",
                                          Author.schema
                                            ~ref_:(Author.ref Turn_id.v) () );
                                      ]
                                    ~required:
                                      [ "id"; "conversationId"; "turnId" ]
                                    ~additional_properties:
                                      (Boolean_schema false) () );
                              ]
                            ~required:
                              [ "conversationId"; "turnId"; "properties" ]
                            ~additional_properties:(Boolean_schema false) () );
                      ]
                    ~required:[ "why" ]
                    ~additional_properties:(Boolean_schema false)
                    ~min_properties:2 ~max_properties:2 ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
