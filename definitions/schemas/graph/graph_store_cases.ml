open Xynolog_protocol_schema

let write tag ~description ~properties ~required =
  Author.schema ~description ~type_:[ Object ]
    ~properties:
      (("write", Author.schema ~type_:[ String ] ~enum:[ String_literal tag ] ())
      :: properties)
    ~required:("write" :: required)
    ~additional_properties:(Boolean_schema false) ()

let read tag ~description ~properties ~required =
  Author.schema ~description ~type_:[ Object ]
    ~properties:
      (("read", Author.schema ~type_:[ String ] ~enum:[ String_literal tag ] ())
      :: properties)
    ~required:("read" :: required) ~additional_properties:(Boolean_schema false)
    ()

let refused =
  ( "refused",
    Author.schema
      ~ref_:
        (Author.ref_at Graph_codec_cases.v
           "/properties/cases/items/properties/annotationRead/oneOf/1/properties/refused")
      ~description:
        "Where the store refuses the write: the word the refusal names. The \
         field whose absence the codec refuses \
         (definitions/tables/graph/codec_cases.ml), the resource an update \
         tried to move an annotation to, or the id of what the graph does not \
         hold. A refused write changes nothing."
      () )

let resource_id = Author.schema ~ref_:(Author.ref Resource_id.v) ()
let annotation_id = Author.schema ~ref_:(Author.ref Annotation_id.v) ()

let entity_types =
  Author.schema
    ~ref_:(Author.ref_at Resource_descriptor.v "/properties/entityTypes")
    ()

let annotation_ids ~description =
  Author.schema ~description ~type_:[ Array ] ~items:annotation_id ()

let conversation_id = Author.schema ~ref_:(Author.ref Conversation_id.v) ()
let turn_id = Author.schema ~ref_:(Author.ref Turn_id.v) ()

let resource_ids ~description =
  Author.schema ~description ~type_:[ Array ] ~items:resource_id
    ~unique_items:true ()

let created =
  Author.schema
    ~ref_:(Author.ref_at Conversation_summary.v "/properties/began")
    ~description:"When its event was recorded." ()

(* A conversation as the graph holds it. *)
let conversation =
  Author.schema ~type_:[ Object ]
    ~properties:
      [
        ("conversationId", conversation_id);
        ( "created",
          Author.schema
            ~ref_:(Author.ref_at Conversation_summary.v "/properties/began")
            () );
        ( "turns",
          Author.schema ~description:"Its turns: a set." ~type_:[ Array ]
            ~items:
              (Author.schema ~type_:[ Object ]
                 ~properties:
                   [
                     ("turnId", turn_id);
                     ( "priorTurnId",
                       Author.schema ~ref_:(Author.ref Turn_id.v)
                         ~description:
                           "The turn it comes after. Absent where it begins \
                            the conversation."
                         () );
                     ( "resourceId",
                       Author.schema ~ref_:(Author.ref Resource_id.v)
                         ~description:
                           "The resource that is its message, held or not."
                         () );
                   ]
                 ~required:[ "turnId"; "resourceId" ]
                 ~additional_properties:(Boolean_schema false) ())
            ~min_items:1 () );
        ( "given",
          resource_ids
            ~description:
              "The resources that are the texts a model was given in it, held \
               or not: a set." );
      ]
    ~required:[ "conversationId"; "created"; "turns"; "given" ]
    ~additional_properties:(Boolean_schema false) ()

let v =
  Author.table_schema "graph" "store-cases"
    (Author.schema
       ~description:
         "definitions/tables/graph/store_cases.ml: what a graph store answers \
          after a history of writes."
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
                              "Done in order, on a graph that holds nothing."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     write "resourceStored"
                                       ~description:
                                         "Stores a resource, or stores it \
                                          again in place of the one held under \
                                          its id."
                                       ~properties:
                                         [
                                           ( "resource",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref
                                                    Resource_descriptor.v)
                                               () );
                                           refused;
                                         ]
                                       ~required:[ "resource" ];
                                     write "resourceChanged"
                                       ~description:
                                         "Changes whether a resource is \
                                          archived, its entity types, or both."
                                       ~properties:
                                         [
                                           ("resourceId", resource_id);
                                           ( "archived",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Resource_descriptor.v
                                                    "/properties/archived")
                                               () );
                                           ("entityTypes", entity_types);
                                           refused;
                                         ]
                                       ~required:[ "resourceId" ];
                                     write "resourceDeleted"
                                       ~description:
                                         "Takes a resource out, and the \
                                          annotations on it."
                                       ~properties:
                                         [ ("resourceId", resource_id) ]
                                       ~required:[ "resourceId" ];
                                     write "annotationStored"
                                       ~description:
                                         "Stores an annotation under its own \
                                          id, or stores it again in place of \
                                          the one held under that id."
                                       ~properties:
                                         [
                                           ( "annotation",
                                             Author.schema
                                               ~ref_:(Author.ref Annotation.v)
                                               () );
                                           refused;
                                         ]
                                       ~required:[ "annotation" ];
                                     write "annotationUpdated"
                                       ~description:
                                         "Replaces the fields of an annotation \
                                          its updates name."
                                       ~properties:
                                         [
                                           ("annotationId", annotation_id);
                                           ( "updates",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Graph_codec_cases.v
                                                    "/properties/cases/items/properties/annotationUpdated/oneOf/0/properties/updates")
                                               () );
                                           refused;
                                         ]
                                       ~required:[ "annotationId"; "updates" ];
                                     write "annotationDeleted"
                                       ~description:"Takes an annotation out."
                                       ~properties:
                                         [ ("annotationId", annotation_id) ]
                                       ~required:[ "annotationId" ];
                                     write "turnStored"
                                       ~description:
                                         "Stores a turn of a conversation, and \
                                          the conversation with the first of \
                                          its turns; or stores it again in \
                                          place of the one held under its id."
                                       ~properties:
                                         [
                                           ("conversationId", conversation_id);
                                           ("turnId", turn_id);
                                           ("priorTurnId", turn_id);
                                           ("resourceId", resource_id);
                                           ("created", created);
                                           refused;
                                         ]
                                       ~required:
                                         [
                                           "conversationId";
                                           "turnId";
                                           "resourceId";
                                           "created";
                                         ];
                                     write "textsGiven"
                                       ~description:
                                         "Says of a conversation that a model \
                                          was given these texts in it, beside \
                                          any it was given before."
                                       ~properties:
                                         [
                                           ("conversationId", conversation_id);
                                           ( "resourceIds",
                                             resource_ids
                                               ~description:
                                                 "The resources that are the \
                                                  texts." );
                                           refused;
                                         ]
                                       ~required:
                                         [ "conversationId"; "resourceIds" ];
                                     write "conversationDeleted"
                                       ~description:
                                         "Takes a conversation out, and its \
                                          turns."
                                       ~properties:
                                         [ ("conversationId", conversation_id) ]
                                       ~required:[ "conversationId" ];
                                     write "cleared"
                                       ~description:
                                         "Takes everything the graph holds out."
                                       ~properties:[] ~required:[];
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
                                     read "resourceRead"
                                       ~description:
                                         "One resource; no `answers` where the \
                                          graph does not hold it."
                                       ~properties:
                                         [
                                           ("resourceId", resource_id);
                                           ( "answers",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref
                                                    Resource_descriptor.v)
                                               () );
                                         ]
                                       ~required:[ "resourceId" ];
                                     read "resourcesListed"
                                       ~description:
                                         "A page of the resources a query \
                                          matches, and how many it matches in \
                                          all."
                                       ~properties:
                                         [
                                           ( "entityTypes",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Resource_descriptor.v
                                                    "/properties/entityTypes")
                                               ~description:
                                                 "Keeps a resource that has \
                                                  any one of them; an empty \
                                                  list keeps every one."
                                               () );
                                           ( "search",
                                             Author.schema
                                               ~description:
                                                 "Keeps a resource in which \
                                                  every word of it appears, \
                                                  and ranks what it keeps."
                                               ~type_:[ String ] () );
                                           ( "archived",
                                             Author.schema
                                               ~description:
                                                 "Keeps the archived, or the \
                                                  rest."
                                               ~type_:[ Boolean ] () );
                                           ( "offset",
                                             Author.schema
                                               ~description:
                                                 "How many of the matches, in \
                                                  order, the page skips."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                           ( "limit",
                                             Author.schema
                                               ~description:
                                                 "The most resources the page \
                                                  holds. No case's is 0."
                                               ~type_:[ Integer ] ~minimum:1.
                                               ~maximum:9007199254740991. () );
                                           ( "answers",
                                             Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "resources",
                                                     Author.schema
                                                       ~description:
                                                         "The page, in the \
                                                          listing's one order, \
                                                          each by its id."
                                                       ~type_:[ Array ]
                                                       ~items:resource_id () );
                                                   ( "total",
                                                     Author.schema
                                                       ~description:
                                                         "How many resources \
                                                          the query matches, \
                                                          on every page."
                                                       ~type_:[ Integer ]
                                                       ~minimum:0.
                                                       ~maximum:
                                                         9007199254740991.
                                                       () );
                                                 ]
                                               ~required:
                                                 [ "resources"; "total" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) () );
                                         ]
                                       ~required:
                                         [
                                           "entityTypes";
                                           "offset";
                                           "limit";
                                           "answers";
                                         ];
                                     read "annotationRead"
                                       ~description:
                                         "One annotation; no `answers` where \
                                          the graph does not hold it. The \
                                          store's read alone: a reader has \
                                          none."
                                       ~properties:
                                         [
                                           ("annotationId", annotation_id);
                                           ( "answers",
                                             Author.schema
                                               ~ref_:(Author.ref Annotation.v)
                                               () );
                                         ]
                                       ~required:[ "annotationId" ];
                                     read "annotationsOfResource"
                                       ~description:
                                         "The annotations on a resource."
                                       ~properties:
                                         [
                                           ("resourceId", resource_id);
                                           ( "answers",
                                             annotation_ids
                                               ~description:
                                                 "Each by its id, newest first."
                                           );
                                         ]
                                       ~required:[ "resourceId"; "answers" ];
                                     read "referencedBy"
                                       ~description:
                                         "What refers to a resource from \
                                          elsewhere: the annotations, on any \
                                          resource, that link to it, and the \
                                          conversations it is a message of or \
                                          a text given in; or the annotations \
                                          of one motivation alone."
                                       ~properties:
                                         [
                                           ("resourceId", resource_id);
                                           ( "motivation",
                                             Author.schema
                                               ~ref_:(Author.ref Motivation.v)
                                               () );
                                           ( "answers",
                                             Author.schema
                                               ~description:
                                                 "Each by its kind and its id, \
                                                  newest first."
                                               ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "kind",
                                                          Author.schema
                                                            ~type_:[ String ]
                                                            ~enum:
                                                              [
                                                                String_literal
                                                                  "annotation";
                                                                String_literal
                                                                  "conversation";
                                                              ]
                                                            () );
                                                        ( "id",
                                                          Author.schema
                                                            ~type_:[ String ]
                                                            ~min_length:1 () );
                                                      ]
                                                    ~required:[ "kind"; "id" ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ())
                                               () );
                                         ]
                                       ~required:[ "resourceId"; "answers" ];
                                     read "conversationRead"
                                       ~description:
                                         "One conversation; no `answers` where \
                                          the graph does not hold it. The \
                                          store's read alone: a reader has \
                                          none."
                                       ~properties:
                                         [
                                           ("conversationId", conversation_id);
                                           ("answers", conversation);
                                         ]
                                       ~required:[ "conversationId" ];
                                     read "connections"
                                       ~description:
                                         "The resources a resource links to, \
                                          one connection for each."
                                       ~properties:
                                         [
                                           ("resourceId", resource_id);
                                           ( "answers",
                                             Author.schema
                                               ~description:
                                                 "A connection for each \
                                                  resource linked to, by its \
                                                  id: a set."
                                               ~type_:[ Object ]
                                               ~additional_properties:
                                                 (Author.schema
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "annotations",
                                                          annotation_ids
                                                            ~description:
                                                              "The references \
                                                               on the resource \
                                                               that link to \
                                                               this one, each \
                                                               by its id: a \
                                                               set." );
                                                        ( "bidirectional",
                                                          Author.schema
                                                            ~description:
                                                              "Whether a \
                                                               reference on \
                                                               this one links \
                                                               back."
                                                            ~type_:[ Boolean ]
                                                            () );
                                                      ]
                                                    ~required:
                                                      [
                                                        "annotations";
                                                        "bidirectional";
                                                      ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ())
                                               () );
                                         ]
                                       ~required:[ "resourceId"; "answers" ];
                                     read "entityTypesCounted"
                                       ~description:
                                         "How many resources have each entity \
                                          type."
                                       ~properties:
                                         [
                                           ( "answers",
                                             Author.schema
                                               ~description:
                                                 "The most first, and by name \
                                                  where two have as many."
                                               ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~type_:[ Object ]
                                                    ~properties:
                                                      [
                                                        ( "type",
                                                          Author.schema
                                                            ~description:
                                                              "An entity type."
                                                            ~type_:[ String ] ()
                                                        );
                                                        ( "count",
                                                          Author.schema
                                                            ~description:
                                                              "How many \
                                                               resources have \
                                                               it."
                                                            ~type_:[ Integer ]
                                                            ~minimum:1.
                                                            ~maximum:
                                                              9007199254740991.
                                                            () );
                                                      ]
                                                    ~required:
                                                      [ "type"; "count" ]
                                                    ~additional_properties:
                                                      (Boolean_schema false) ())
                                               () );
                                         ]
                                       ~required:[ "answers" ];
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
