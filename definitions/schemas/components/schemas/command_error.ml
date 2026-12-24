open Xynolog_protocol_schema

let v =
  Author.component "CommandError"
    (Author.schema
       ~description:
         "Error response for failed bus commands. Replaces native Error \
          objects on the EventBus so payloads are serializable and \
          OpenAPI-typed."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema
               ~description:
                 "Machine-readable failure class, for consumers that must \
                  BRANCH on why a command failed rather than log it. Optional \
                  and deliberately sparse: absent means 'no class declared', \
                  and every existing failure stays that way. An enum rather \
                  than a free string so the vocabulary has an owner — an \
                  unconstrained code is a mirror with no gate, and adding one \
                  should be a deliberate spec change. `message` remains the \
                  human-readable text and is unaffected. Members: \
                  `peer-unavailable` — the channel this command was sent on \
                  has no subscriber, i.e. the service that answers it has not \
                  connected yet. Transient by nature (a peer still starting), \
                  which is what distinguishes it from a refusal: retrying is \
                  the correct response. `not-found` — what this command named \
                  is not here: a resource, or an annotation on one, that this \
                  knowledge base as the Archivist holds it does not have, or a \
                  job the queue has no record of. A verdict, not a symptom, so \
                  unlike `peer-unavailable` retrying is pointless. Of \
                  `browse:resource-requested` it is never the answer of a view \
                  that is missing or behind, so a consumer may act \
                  destructively on that one (the SDK deletes a restored tab). \
                  Absence is not denial: a future 'exists, but not for you' \
                  must travel as its own code, never as this one. \
                  `unauthorized` — that code: the caller is authenticated but \
                  not permitted to do what it asked. A verdict about the \
                  CALLER, not the resource, so retrying under the same \
                  credential cannot succeed and a consumer must never spin on \
                  it; emitted by `job:claim` for a caller whose token carries \
                  no worker role. `none-pending` — a declined claim, not an \
                  error: the queue holds no pending job of the requested \
                  types. Nothing went wrong; the one code a consumer PARKS on, \
                  meaning 'nothing to do until a wake-up'. Emitted by \
                  `job:claim` only. `too-large` — the answer is larger than a \
                  message of the bus may be. A verdict about what was asked \
                  for: the same request is refused again, and one that asks \
                  for less may be answered. Emitted by `job:list-requested` \
                  for a page, which a smaller `limit` makes smaller. A \
                  `job:claim` refusal carrying neither `unauthorized` nor \
                  `none-pending` is unclassified — a malformed record or a \
                  missing injection — and a consumer treats it as 'log it, \
                  assume nothing'."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "peer-unavailable";
                   String_literal "not-found";
                   String_literal "unauthorized";
                   String_literal "none-pending";
                   String_literal "too-large";
                 ]
               () );
           ( "message",
             Author.schema ~description:"Human-readable error message"
               ~type_:[ String ] () );
           ( "details",
             Author.schema
               ~description:
                 "Optional additional context (stack trace, field name, etc.)"
               ~type_:[ String ] () );
         ]
       ~required:[ "message" ] ())
