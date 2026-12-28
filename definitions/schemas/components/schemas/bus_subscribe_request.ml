open Xynolog_protocol_schema

let v =
  Author.component "BusSubscribeRequest"
    (Author.schema
       ~description:
         "Subscription matrix for the bus stream. `global` channels are \
          delivered unscoped; each `scoped` entry subscribes the connection to \
          one resource scope's channels, optionally resuming from that scope's \
          last-seen persisted event id. At least one global channel or one \
          scoped entry is required, and no scope may appear in two entries."
       ~type_:[ Object ]
       ~properties:
         [
           ( "global",
             Author.schema ~description:"Unscoped channels to subscribe to."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ~min_length:1 ())
               () );
           ( "pendingReplies",
             Author.schema
               ~description:
                 "Correlation ids of requests this client still awaits a reply \
                  to. The gateway writes every reply it still retains for them \
                  (for `x-xynolog-limits.replyRetentionSeconds` after it was \
                  published) as an ordinary frame with its ReplyEventId, so a \
                  reply that also arrived live dedups client-side. A client \
                  can have no more pending than it may have unanswered \
                  requests, so this bound is also the number of unanswered \
                  requests `POST /bus/emit` allows a client."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ~min_length:1 ())
               ~max_items:256 () );
           ( "scoped",
             Author.schema
               ~description:
                 "Per-resource-scope subscriptions, at most 512 on one \
                  connection. Scopes must be unique across entries."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "scope",
                          Author.schema ~ref_:(Author.ref Resource_id.v)
                            ~description:"Resource scope (a resourceId)." () );
                        ( "channels",
                          Author.schema
                            ~description:
                              "Channels to subscribe within this scope."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ] ~min_length:1 ())
                            ~min_items:1 () );
                        ( "lastEventId",
                          Author.schema
                            ~description:
                              "This scope's last-seen PersistedEventId. The \
                               gateway replays this scope's persisted events \
                               after it — those on the entry's channels — \
                               before the live tail, and writes a scoped \
                               `bus:resume-gap` (BusResumeGap) when it cannot \
                               cover the gap. Absent for a scope the client \
                               has been given no such id on: the gateway then \
                               writes a `bus:resume-gap` whose id is one."
                            ~type_:[ String ] () );
                      ]
                    ~required:[ "scope"; "channels" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~max_items:512 () );
           ( "clientId",
             Author.schema
               ~description:
                 "Routing address for correlated replies: a UUID minted once \
                  per bus-client lifetime — per actor, not per connection, so \
                  it survives a reconnect and two overlapping connections \
                  share it. A correlated reply is delivered to a connection \
                  only when its request was emitted under the same clientId by \
                  the same principal. Not authentication — the bearer token \
                  stays that — and never echoed into any payload or broadcast \
                  frame."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "clientId" ] ~additional_properties:(Boolean_schema false) ())
