open Xynolog_protocol_schema

let v =
  Author.component "PrincipalProfileCommand"
    (Author.schema
       ~description:
         "Bus command saying what a principal is called. The gateway publishes \
          it when a principal ACTS, carrying the display name it just verified \
          on its token, a person's or an agent's. Nobody else may emit it, so \
          a name on the record is its issuer's and never its owner's own word. \
          The Stower persists it as principal:profiled, and only when the name \
          differs from the latest one recorded for that DID — so the log holds \
          one line per name a principal has had, not one per act. A name is a \
          fact ABOUT an identity, never part of the record of an act: no \
          artifact carries it, and readers resolve it from the profiles \
          projection. Published for a person and for an agent alike; never for \
          a request that merely reads."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The principal's DID, injected by the /bus/emit gateway from \
                  the verified token. Clients do not set this."
               () );
           ( "name",
             Author.schema
               ~description:
                 "The display name: the issuer's `name` claim, as verified on \
                  the token that carried an act. A token with no name produces \
                  no command — the issuer is where a principal's name is set, \
                  and absence is recorded as absence."
               ~type_:[ String ] () );
         ]
       ~required:[ "name" ] ())
