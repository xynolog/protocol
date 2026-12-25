open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "ArchivistStreamName"
    (Author.schema
       ~description:
         "What a stream of the record is called, by what it is of: \
          `resources/` and a resource's id, `vocabulary`, `principals/` and \
          the DID of a person or an agent, as it is spelled, or \
          `conversations/` and a conversation's id. `xyno:`, the knowledge \
          base's DID, `/` and this name are the link to what the stream is of. \
          Its pattern is `streams` in definitions/tables/archivist/layout.ml: \
          each kind's `name`, its id's own pattern in place of the id."
       ~type_:[ String ]
       ~pattern:
         ("^(resources/" ^ Resource_id.id ^ "|vocabulary|principals/"
        ^ Principal_did.did ^ "|conversations/" ^ Conversation_id.id ^ ")$")
       ())
