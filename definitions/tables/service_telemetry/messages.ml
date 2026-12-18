open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Service_telemetry_messages

let v =
  Author.table "service-telemetry" "messages" ~stamp
    {
      comment =
        "The messages more than one service logs that a reader of its output \
         relies on, word for word: each service's own messages.ml in \
         definitions/tables/ holds the messages it alone logs, and \
         definitions/tables/worker/messages.ml holds what the inference \
         drivers and a limits answer log, which a Worker service and a \
         Librarian both log. `services` is \
         each service that logs every row of `logged`. `logged` is each such \
         message, at its `level`, with the facts named in `fields`, each of \
         the form given, and the facts named in `carries` beside them. A \
         field's `{name}` is filled as the row's `situation` says, and nothing \
         else in it varies.";
      services = [ Librarian; Smelter; Weaver; Worker ];
      logged =
        [
          {
            name = "confirmed";
            level = Info;
            situation =
              "A knowledge base that answered `browse:kb-requested` with the \
               domain the service's document names for it, which the service \
               then serves (LIBRARIAN.md § Boot, SMELTER.md § Boot, WEAVER.md \
               § Boot, WORKER-SERVICE.md R1): `{domain}` is that domain, and \
               `{did}` the DID the knowledge base names the service's agent \
               by.";
            message = "Knowledge base confirmed";
            fields = [ ("domain", "{domain}"); ("did", "{did}") ];
            carries = [];
          };
        ];
    }
