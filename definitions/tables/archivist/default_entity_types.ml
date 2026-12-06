open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_default_entity_types

let v =
  Author.table "archivist" "default-entity-types" ~stamp
    {
      comment =
        "AUTHORITY for the vocabulary an Archivist seeds at boot (ARCHIVIST.md \
         § Boot and shutdown, step 8): each of `entityTypes` that the \
         `__system__` stream has not recorded is added, in this order, as a \
         `frame:entity-type-added` sent by the knowledge base itself \
         (`did:web:<domain>`), before the Archivist subscribes to its \
         channels; its facts are the first it publishes.";
      entity_types =
        [
          "Person";
          "Organization";
          "Location";
          "Event";
          "Concept";
          "Product";
          "Technology";
          "Date";
          "Author";
        ];
    }
