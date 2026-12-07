open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_connection_states

let v =
  Author.table "client" "connection-states" ~stamp
    {
      comment =
        "The states of a client's stream and the moves between them \
         (contract/TRANSPORT-HTTP.md § Connection lifecycle). `state` is a \
         value of definitions/schemas/client/types/connection_state.ml, each \
         once and in its order; `moves` the states a client moves to from it, \
         and no other: a client that reports a move the row does not list is \
         wrong. `open` is reported only once the subscribe response is \
         streaming, never while the request is pending, and a request waits on \
         it before it is sent. Every SDK generates its ConnectionState and the \
         moves from this table.";
      states =
        [
          {
            state = Initial;
            meaning = "Before the client has started its stream.";
            moves = [ Connecting; Unauthenticated; Closed ];
          };
          {
            state = Connecting;
            meaning = "A subscribe request is in flight and no stream is live.";
            moves = [ Open; Reconnecting; Unauthenticated; Closed ];
          };
          {
            state = Open;
            meaning =
              "A stream is live. A changed subscription is handed to a new \
               stream while this state holds: it is left only when the stream \
               drops.";
            moves = [ Reconnecting; Closed ];
          };
          {
            state = Reconnecting;
            meaning =
              "The stream dropped, or a connect failed with none live; the \
               client is retrying.";
            moves = [ Connecting; Degraded; Unauthenticated; Closed ];
          };
          {
            state = Degraded;
            meaning =
              "Has been `reconnecting` for longer than `degradedThresholdMs`.";
            moves = [ Connecting; Unauthenticated; Closed ];
          };
          {
            state = Unauthenticated;
            meaning =
              "Not attempting: the client has no token, or the gateway refused \
               the one it has (contract/TRANSPORT-CONTRACT.md § A refused \
               credential).";
            moves = [ Connecting; Closed ];
          };
          {
            state = Closed;
            meaning = "The client was stopped or disposed. Terminal.";
            moves = [];
          };
        ];
    }
