open Xynolog_protocol_schema

let v =
  Author.component "BusResumeGap"
    (Author.schema
       ~description:
         "The payload of `bus:resume-gap`: a scope's `lastEventId` could not \
          be honoured, so the client cannot trust that it has every persisted \
          event of that scope and must refetch what it caches for it. Written \
          by the gateway, never by a participant."
       ~type_:[ Object ]
       ~properties:
         [
           ( "scope",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The scope of the subscription entry whose watermark failed."
               () );
           ( "lastSeenId",
             Author.schema ~description:"The watermark the entry carried."
               ~type_:[ String ] () );
           ( "reason",
             Author.schema
               ~description:
                 "`unparseable-last-event-id`: the watermark is not a \
                  PersistedEventId. `scope-mismatch`: it names another scope. \
                  `retention-exceeded`: the record no longer holds the events \
                  after it (what it still holds is replayed first). \
                  `query-error`: the record could not be read."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "unparseable-last-event-id";
                   String_literal "scope-mismatch";
                   String_literal "retention-exceeded";
                   String_literal "query-error";
                 ]
               () );
         ]
       ~required:[ "scope"; "lastSeenId"; "reason" ]
       ~additional_properties:(Boolean_schema false) ())
