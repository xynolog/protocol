open Xynolog_protocol_schema

let file ~what ~more ~required =
  Author.schema ~description:what ~type_:[ Object ]
    ~properties:
      ([
         ( "path",
           Author.schema
             ~description:"Its path from the root of the working tree."
             ~type_:[ String ] ~min_length:1 () );
         ( "text",
           Author.schema ~description:"Its bytes, as the UTF-8 text they are."
             ~type_:[ String ] () );
       ]
      @ more)
    ~required:([ "path"; "text" ] @ required)
    ~additional_properties:(Boolean_schema false) ()

let list_of description items =
  Author.schema ~description ~type_:[ Array ] ~items ~min_items:1 ()

let v =
  Author.table_schema "archivist" "example-cases"
    (Author.schema
       ~description:
         "definitions/tables/archivist/example_cases.ml: a whole knowledge \
          base, small and invented, and the state its record adds up to."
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
                        ( "content",
                          list_of
                            "Each file of the working tree that is outside the \
                             knowledge base's folder: what people wrote."
                            (file ~what:"A file of the working tree." ~more:[]
                               ~required:[]) );
                        ( "files",
                          list_of
                            "Each file in the knowledge base's folder. It is \
                             of one kind of \
                             definitions/tables/archivist/layout.ml's `files`, \
                             and every kind is here."
                            (file ~what:"A file in the knowledge base's folder."
                               ~more:
                                 [
                                   ( "value",
                                     Author.schema
                                       ~comment:
                                         "What `text` reads as, where it is \
                                          YAML, held to the schema of the \
                                          file's kind. Absent where it is \
                                          anything else."
                                       () );
                                 ]
                               ~required:[]) );
                        ( "derived",
                          list_of
                            "Each file the Archivist makes of the record, as \
                             definitions/tables/archivist/derived.ml lists \
                             their kinds."
                            (Author.schema ~description:"A derived file."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "path",
                                     Author.schema
                                       ~description:
                                         "Its path from the state directory."
                                       ~type_:[ String ] ~min_length:1 () );
                                   ( "value",
                                     Author.schema
                                       ~comment:
                                         "The JSON it holds, held to the \
                                          schema of the file's kind."
                                       () );
                                 ]
                               ~required:[ "path"; "value" ]
                               ~additional_properties:(Boolean_schema false) ())
                        );
                        ( "conversations",
                          list_of
                            "What each conversation's events add up to. No \
                             file holds it: the Archivist answers it."
                            (Author.schema ~description:"A conversation."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "conversation",
                                     Author.schema
                                       ~comment:
                                         "The Conversation it is \
                                          (definitions/schemas/components/schemas/conversation.ml)."
                                       () );
                                   ( "runs",
                                     Author.schema
                                       ~description:
                                         "Each of its runs, with its tool \
                                          calls."
                                       ~type_:[ Array ]
                                       ~items:
                                         (Author.schema
                                            ~comment:
                                              "The ConversationRunDetail it is \
                                               (definitions/schemas/components/schemas/conversation_run_detail.ml)."
                                            ())
                                       () );
                                 ]
                               ~required:[ "conversation"; "runs" ]
                               ~additional_properties:(Boolean_schema false) ())
                        );
                      ]
                    ~required:
                      [ "why"; "content"; "files"; "derived"; "conversations" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
