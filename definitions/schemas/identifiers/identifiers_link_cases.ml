open Xynolog_protocol_schema

let why =
  ( "why",
    Author.schema
      ~ref_:
        (Author.ref_at Case_table.v "/properties/cases/items/properties/why")
      () )

let nullable_id description id =
  Author.schema ~description
    ~any_of:
      [
        Author.schema ~ref_:(Author.ref id) (); Author.schema ~type_:[ Null ] ();
      ]
    ()

let knowledge_base description =
  ("knowledgeBase", Author.schema ~description ~ref_:(Author.ref Kb_did.v) ())

(* What a link names, in a case whose link is its member [link]. *)
let named link description =
  Author.schema ~type_:[ Array ]
    ~items:
      (Author.schema ~type_:[ Object ]
         ~properties:
           [
             why;
             (link, Author.schema ~description ~type_:[ String ] ());
             knowledge_base
               "The knowledge base the link names, or whose resource or \
                annotation it names.";
             ( "resourceId",
               nullable_id
                 "The resource the link names, or whose annotation it names; \
                  null in a knowledge base's own."
                 Resource_id.v );
             ( "annotationId",
               nullable_id
                 "The annotation the link names; null in a link that names \
                  none."
                 Annotation_id.v );
           ]
         ~required:
           [ "why"; link; "knowledgeBase"; "resourceId"; "annotationId" ]
         ~additional_properties:(Boolean_schema false) ())
    ~min_items:1 ()

let v =
  Author.table_schema "identifiers" "link-cases"
    (Author.schema
       ~description:
         "definitions/tables/identifiers/link_cases.ml: how a link to a \
          knowledge base, to a resource of one or to an annotation is written \
          and read."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "links",
             named "link" "The link, as it is written and as it is read." );
           ( "spellings",
             named "spelling"
               "A link that is read, and is not how what it names is written."
           );
           ( "unwritable",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        why;
                        knowledge_base "A knowledge base no link names.";
                        ( "reason",
                          Author.schema
                            ~description:
                              "Why: its own link would be read as a resource's \
                               or as an annotation's, while its resources and \
                               their annotations have links; or its did is no \
                               did:web, and no link names it or anything in \
                               it."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "reads-as-resource";
                                String_literal "reads-as-annotation";
                                String_literal "not-did-web";
                              ]
                            () );
                      ]
                    ~required:[ "why"; "knowledgeBase"; "reason" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "refused",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        why;
                        ( "link",
                          Author.schema
                            ~description:
                              "What is read, and is no link: its characters as \
                               they are given."
                            ~type_:[ String ] () );
                      ]
                    ~required:[ "why"; "link" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "links"; "spellings"; "unwritable"; "refused" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
