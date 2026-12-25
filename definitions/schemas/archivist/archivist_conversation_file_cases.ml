open Xynolog_protocol_schema

let why =
  ( "why",
    Author.schema
      ~ref_:
        (Author.ref_at Case_table.v "/properties/cases/items/properties/why")
      () )

let rows description properties =
  Author.schema ~description ~type_:[ Array ] ~min_items:1
    ~items:
      (Author.schema ~type_:[ Object ] ~properties:(why :: properties)
         ~required:("why" :: List.map fst properties)
         ~additional_properties:(Boolean_schema false) ())
    ()

let resource_id =
  ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ())

let text description = Author.schema ~description ~type_:[ String ] ()

let v =
  Author.table_schema "archivist" "conversation-file-cases"
    (Author.schema
       ~description:
         "definitions/tables/archivist/conversation_file_cases.ml: the \
          resources the Archivist makes for conversations, whose ids and facts \
          no sender states."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "messages",
             rows "A turn's two ids, and the id of its message's resource."
               [
                 ( "conversationId",
                   Author.schema ~ref_:(Author.ref Conversation_id.v) () );
                 ("turnId", Author.schema ~ref_:(Author.ref Turn_id.v) ());
                 resource_id;
               ] );
           ( "given",
             rows "A text given to a model, and the resource that keeps it."
               [
                 ( "madeAs",
                   Author.schema ~ref_:(Author.ref Made_as.v)
                     ~description:"Which of the two it is." () );
                 ("sent", text "The text as it is uploaded.");
                 ("kept", text "The resource's content.");
                 ("name", text "The resource's name.");
                 ("format", text "The resource's media type.");
                 ("contentChecksum", text "SHA-256 of what is kept.");
                 resource_id;
               ] );
         ]
       ~required:[ "messages"; "given" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
