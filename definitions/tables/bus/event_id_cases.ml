open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Bus_event_id_cases

let v =
  Author.table "bus" "event-id-cases" ~stamp
    {
      comment =
        "The id of each `bus-event` message the gateway writes \
         (TRANSPORT-HTTP.md § Event ids), which BusEventMessage's `id` admits \
         in three forms. THE RULE takes the first of these that applies. A \
         frame with a `scope` whose payload carries an integer \
         `metadata.sequenceNumber` is persisted: its id is \
         `p-<scope>-<sequenceNumber>` (PersistedEventId). It is an event of \
         the record, or the `bus:resume-gap` that stands for every event up to \
         that one. A frame with a `correlationId` is a reply: its id is \
         `e-<channel>:<correlationId>` (ReplyEventId). Any other frame is \
         ephemeral: its id is `e-` and the UUID the frame was given when it \
         was published, the same on every connection that carries it and \
         through every replica (EphemeralEventId). Any other `bus:resume-gap`, \
         which the gateway makes for one connection alone, is ephemeral, with \
         an id of its own. A case gives a frame, as BusFrame states one, and \
         the id it is carried under.";
      cases =
        [
          {
            why = "A scoped frame of the record, with its sequence: persisted.";
            frame =
              {
                channel = "mark:added";
                correlation_id = None;
                payload =
                  `Assoc [ ("metadata", `Assoc [ ("sequenceNumber", `Int 7) ]) ];
                scope = Some "res-1";
              };
            id = Persisted { persisted = "p-res-1-7" };
          };
          {
            why =
              "A persisted frame is persisted even when it carries a \
               correlationId.";
            frame =
              {
                channel = "mark:added";
                correlation_id = Some "c-1";
                payload =
                  `Assoc [ ("metadata", `Assoc [ ("sequenceNumber", `Int 8) ]) ];
                scope = Some "res-1";
              };
            id = Persisted { persisted = "p-res-1-8" };
          };
          {
            why = "A scope whose own id holds hyphens is the scope whole.";
            frame =
              {
                channel = "mark:added";
                correlation_id = None;
                payload =
                  `Assoc [ ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]) ];
                scope = Some "res-a-b";
              };
            id = Persisted { persisted = "p-res-a-b-1" };
          };
          {
            why =
              "A gap that says where it stands in the record: persisted, under \
               the last event it stands for.";
            frame =
              {
                channel = "bus:resume-gap";
                correlation_id = None;
                payload =
                  `Assoc
                    [
                      ("scope", `String "res-1");
                      ("reason", `String "no-last-event-id");
                      ("metadata", `Assoc [ ("sequenceNumber", `Int 12) ]);
                    ];
                scope = Some "res-1";
              };
            id = Persisted { persisted = "p-res-1-12" };
          };
          {
            why = "A gap that does not say where it stands: ephemeral.";
            frame =
              {
                channel = "bus:resume-gap";
                correlation_id = None;
                payload =
                  `Assoc
                    [
                      ("scope", `String "res-1");
                      ("lastSeenId", `String "p-res-1-3");
                      ("reason", `String "query-error");
                    ];
                scope = None;
              };
            id = Ephemeral;
          };
          {
            why = "A frame with a correlationId and no scope: a reply.";
            frame =
              {
                channel = "browse:resource-result";
                correlation_id = Some "c-2";
                payload = `Assoc [];
                scope = None;
              };
            id = Reply { reply = "e-browse:resource-result:c-2" };
          };
          {
            why =
              "A scoped frame without a sequence, with a correlationId: a \
               reply.";
            frame =
              {
                channel = "mark:create-ok";
                correlation_id = Some "c-3";
                payload = `Assoc [];
                scope = Some "res-1";
              };
            id = Reply { reply = "e-mark:create-ok:c-3" };
          };
          {
            why =
              "A sequence on a frame with no scope does not persist it: a \
               reply.";
            frame =
              {
                channel = "mark:added";
                correlation_id = Some "c-4";
                payload =
                  `Assoc [ ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]) ];
                scope = None;
              };
            id = Reply { reply = "e-mark:added:c-4" };
          };
          {
            why = "An unscoped frame with no correlationId: ephemeral.";
            frame =
              {
                channel = "beckon:focus";
                correlation_id = None;
                payload = `Assoc [];
                scope = None;
              };
            id = Ephemeral;
          };
          {
            why =
              "A scoped frame with neither a sequence nor a correlationId: \
               ephemeral.";
            frame =
              {
                channel = "beckon:focus";
                correlation_id = None;
                payload = `Assoc [];
                scope = Some "res-1";
              };
            id = Ephemeral;
          };
        ];
    }
