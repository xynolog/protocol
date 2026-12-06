open Xynolog_protocol_schema

let v =
  Author.component "AttributedEvent"
    (Author.schema
       ~description:
         "A persisted event as a history reply carries it: the stored event, \
          and the agent its `userId` identifies. The agent is derived when the \
          reply is made — the DID read into a Person or a Software agent, and \
          a Person's name filled in from the knowledge base's profiles — and \
          is stored nowhere. A Person the record does not name carries no \
          `name`."
       ~type_:[ Object ]
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Stored_event_response.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "agent",
                   Author.schema ~ref_:(Author.ref Agent.v)
                     ~description:"Who `userId` is." () );
               ]
             ~required:[ "agent" ] ();
         ]
       ())
