open Xynolog_protocol_schema

let v =
  Author.component "PrincipalProfiledPayload"
    (Author.schema
       ~description:
         "Payload for principal:profiled — what this principal is called, as \
          the issuer's verified `name` claim said or as the principal said of \
          itself, recorded once per change (system-level, no resourceId). The \
          event's `userId` is the principal's DID; this payload is the fact \
          about it. Provenance never reads it: every artifact joins on the DID \
          alone, and this is projected into profiles.json for readers to \
          resolve against. Two lines for one DID mean the name changed, and \
          the timestamps say when — which is why no artifact ever had to \
          freeze a copy."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema
               ~description:
                 "The display name as of this event: from the issuer's \
                  verified `name` claim, or what the principal said of itself."
               ~type_:[ String ] () );
         ]
       ~required:[ "name" ] ())
