open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Graph_schema

let v =
  Author.table "graph" "schema" ~stamp
    {
      comment =
        "The shape of the graph every store keeps (WEAVER.md § What the graph \
         holds), as a reader of a store finds it: each kind of node by its \
         label, the property it is one of its kind by (`key`) and the \
         properties a reader finds one by (`lookups`); each kind of \
         relationship by its type, the kind of node it goes from and the kind \
         it goes to; and the stub. What a node holds is its codec row, the \
         `properties` and `json` of definitions/tables/graph/codec_cases.ml's \
         part that `row` names; a node without a row holds its key alone. How \
         a store spells a node, a list or a property is its own dialect, as \
         definitions/tables/graph/codec_cases.ml says of a row. What a link, a \
         turn or a conversation goes to and the graph has not been given yet \
         is a stub: a node holding its key and the marker, `true`, and nothing \
         else. It is not a resource the graph holds: no read answers it, lists \
         it, counts it or follows it. Storing the resource fills it in, and \
         the marker goes. A store makes what else it likes of its own, such as \
         a second label or an index; no reader reads it.";
      nodes =
        {
          resource =
            {
              label = "Resource";
              row = Some "resourceStored";
              key = "id";
              lookups = [ "name"; "entityTypes" ];
            };
          annotation =
            {
              label = "Annotation";
              row = Some "annotationStored";
              key = "id";
              lookups = [ "resourceId" ];
            };
          entity_type =
            { label = "EntityType"; row = None; key = "name"; lookups = [] };
          conversation =
            {
              label = "Conversation";
              row = Some "conversationStored";
              key = "id";
              lookups = [];
            };
          turn =
            {
              label = "Turn";
              row = Some "turnStored";
              key = "id";
              lookups = [ "conversationId" ];
            };
        };
      relationships =
        {
          belongs_to =
            {
              type_ = "BELONGS_TO";
              from = "annotation";
              to_ = "resource";
              says =
                "The resource the annotation is on, the one its row's \
                 `resourceId` names. An annotation has one.";
            };
          references =
            {
              type_ = "REFERENCES";
              from = "annotation";
              to_ = "resource";
              says =
                "The resource the annotation links to, the one its row's \
                 `source` names, held or a stub. An annotation has one where \
                 its row has a `source`, and none where it has not.";
            };
          tagged_as =
            {
              type_ = "TAGGED_AS";
              from = "annotation";
              to_ = "entityType";
              says =
                "One of the annotation's entity tags, the entity type of that \
                 name. An annotation has one to each of its tags.";
            };
          part_of =
            {
              type_ = "PART_OF";
              from = "turn";
              to_ = "conversation";
              says =
                "The conversation the turn is in, the one its row's \
                 `conversationId` names. A turn has one.";
            };
          comes_after =
            {
              type_ = "COMES_AFTER";
              from = "turn";
              to_ = "turn";
              says =
                "The turn, of the same conversation, that the turn comes \
                 after. A turn has one, or none where it begins its \
                 conversation. Two turns that come after one are two branches.";
            };
          has_message =
            {
              type_ = "HAS_MESSAGE";
              from = "turn";
              to_ = "resource";
              says =
                "The resource that is the turn's message, held or a stub. A \
                 turn has one.";
            };
          was_given =
            {
              type_ = "WAS_GIVEN";
              from = "conversation";
              to_ = "resource";
              says =
                "A text a model was given in the conversation, held or a stub. \
                 A conversation has one to each text, however many of its runs \
                 were given it.";
            };
        };
      stub = { node = "resource"; marker = "stub" };
    }
