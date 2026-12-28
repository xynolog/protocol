open Xynolog_protocol_schema

let v =
  Author.component "PersistedEventId"
    (Author.schema
       ~description:
         "`p-<scope>-<sequenceNumber>` — the id of a persisted event delivered \
          on a scoped subscription, or of the `bus:resume-gap` that stands for \
          every event up to that one. Resumable: send it back as that scope's \
          `lastEventId`. Stable across connections, so a client dedups by it."
       ~type_:[ String ] ~pattern:"^p-.+-[0-9]+$" ())
