open Xynolog_protocol_schema

let v =
  Author.component "PrincipalProfiledPayload"
    (Author.schema
       ~description:
         "Payload for principal:profiled — what this principal is called, as \
          the issuer's verified `name` claim said, recorded once per change in \
          that principal's own stream. The event's `userId` is the principal's \
          DID; this payload is the fact about it. Provenance never reads it: \
          every artifact joins on the DID alone, and this is projected into \
          `profiles` of definitions/tables/archivist/derived.ml for readers to \
          resolve against. Two lines for one DID mean the name changed, and \
          the timestamps say when — which is why no artifact ever had to \
          freeze a copy."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema
               ~description:
                 "The display name as of this event: the issuer's verified \
                  `name` claim."
               ~type_:[ String ] () );
         ]
       ~required:[ "name" ] ())
