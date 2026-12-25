open Xynolog_protocol_schema

let why =
  ( "why",
    Author.schema
      ~ref_:
        (Author.ref_at Case_table.v "/properties/cases/items/properties/why")
      () )

let knowledge_base description =
  ("knowledgeBase", Author.schema ~description ~ref_:(Author.ref Kb_did.v) ())

(* One of the things a link may name, [kind], and the ids that say which. *)
let thing kind description ids =
  Author.schema ~description ~type_:[ Object ]
    ~properties:
      (("kind", Author.schema ~type_:[ String ] ~enum:[ String_literal kind ] ())
      :: List.map
           (fun (name, id) -> (name, Author.schema ~ref_:(Author.ref id) ()))
           ids)
    ~required:("kind" :: List.map fst ids)
    ~additional_properties:(Boolean_schema false) ()

let names =
  Author.schema
    ~description:
      "What the link names. A `kind` that is one of `streams` in \
       definitions/tables/archivist/layout.ml is what a stream of that kind is \
       of."
    ~one_of:
      [
        thing "knowledge-base" "The knowledge base itself." [];
        thing "resource" "A resource of it." [ ("resourceId", Resource_id.v) ];
        thing "annotation" "An annotation on a resource of it."
          [ ("resourceId", Resource_id.v); ("annotationId", Annotation_id.v) ];
        thing "vocabulary" "Its vocabulary." [];
        thing "principal"
          "A person or an agent, as the knowledge base records them."
          [ ("principalDid", Principal_did.v) ];
        thing "conversation" "A conversation in it."
          [ ("conversationId", Conversation_id.v) ];
      ]
    ()

(* What a link names, in a case whose link is its member [link], [names] the
   schema of it. *)
let named link description names =
  Author.schema ~type_:[ Array ]
    ~items:
      (Author.schema ~type_:[ Object ]
         ~properties:
           [
             why;
             (link, Author.schema ~description ~type_:[ String ] ());
             knowledge_base
               "The knowledge base the link names, or that has what it names.";
             ("names", names);
           ]
         ~required:[ "why"; link; "knowledgeBase"; "names" ]
         ~additional_properties:(Boolean_schema false) ())
    ~min_items:1 ()

let v =
  Author.table_schema "identifiers" "link-cases"
    (Author.schema
       ~description:
         "definitions/tables/identifiers/link_cases.ml: how a link to a \
          knowledge base, or to something in one, is written and read."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "links",
             named "link" "The link, as it is written and as it is read." names
           );
           ( "spellings",
             named "spelling"
               "A link that is read, and is not how what it names is written."
               (Author.schema
                  ~ref_:
                    (Author.local "/properties/links/items/properties/names")
                  ()) );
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
       ~required:[ "links"; "spellings"; "refused" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
