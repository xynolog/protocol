open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Bus_answer_cases

let v =
  Author.table "bus" "answer-cases" ~stamp
    {
      comment =
        "What a service's answer to one request of an operation sends, as \
         every SDK's `answer` (definitions/tables/client/surface.ml `wire`) \
         must send it. A service reads the requests of an operation on its \
         request channel, each as that channel's (`frames`, or `heard` for a \
         stream of several channels), and hands each to `answer` with the \
         operation and a handler. THE RULE. A request delivered as its \
         channel's is handed to the handler, in the trace it was delivered in \
         (definitions/schemas/client/types/delivered.ml `trace`). What the \
         handler answers with is sent on the operation's result channel. A \
         CommandError it fails with is sent on the operation's failure channel \
         as it is. An error of its language's own that it fails with, which is \
         no CommandError, is sent there as a CommandError whose `message` is \
         that error's message, and nothing else of it. A failure states again, \
         beside the error, each member the failure's schema requires beyond \
         CommandError's, as the request states it: `browse:directory-failed` \
         the request's `path`, `match:search-failed` its `referenceId`. A \
         REFUSAL, given in place of a request whose payload is not its \
         channel's, is never handed to the handler. It is answered on the \
         operation's failure channel, as a CommandError whose `message` says \
         `a frame on `, the channel, ` is not that channel's: ` and then its \
         first fault in the words every SDK says one in \
         (definitions/tables/client/fault_words.ml), beside each member the \
         failure names as the refused payload states it, when it can be: when \
         the refusal carries a correlation id, and the refused payload states \
         each member the failure names as the failure's schema allows it. \
         Otherwise nobody can be told, and it is not answered. WHAT IS SENT \
         carries the request's correlation id on its envelope, and none when \
         the request carried none. When the send fails, `answer` fails with \
         its error, a refusal's answer included. A CASE is the `operation`, \
         the `frame` its transport carried on the operation's request channel, \
         what the handler does when it is handed the request (`handled`: it \
         `answers` with a result, `fails` with a CommandError, or `raises` an \
         error of its language's own with that message; left out, it is never \
         handed one), and what the answer `sends`, the channel, the payload \
         and the correlation id, or null when it sends nothing.";
      cases =
        [
          {
            why =
              "a request the handler answers is answered on the result \
               channel, under its correlation id";
            operation = Gather_limits_requested;
            frame =
              {
                channel = "gather:limits-requested";
                correlation_id = Some "c-1";
                payload = `Assoc [];
                scope = None;
              };
            handled =
              Some
                (Answers
                   {
                     answers =
                       `Assoc [ ("response", `Assoc [ ("limits", `List []) ]) ];
                   });
            sends =
              Some
                {
                  channel = "gather:limits-result";
                  correlation_id = Some "c-1";
                  payload =
                    `Assoc [ ("response", `Assoc [ ("limits", `List []) ]) ];
                  scope = None;
                };
          };
          {
            why =
              "a request that carried no correlation id is handed to the \
               handler, and its answer carries none";
            operation = Gather_limits_requested;
            frame =
              {
                channel = "gather:limits-requested";
                correlation_id = None;
                payload = `Assoc [];
                scope = None;
              };
            handled =
              Some
                (Answers
                   {
                     answers =
                       `Assoc [ ("response", `Assoc [ ("limits", `List []) ]) ];
                   });
            sends =
              Some
                {
                  channel = "gather:limits-result";
                  correlation_id = None;
                  payload =
                    `Assoc [ ("response", `Assoc [ ("limits", `List []) ]) ];
                  scope = None;
                };
          };
          {
            why =
              "a CommandError the handler fails with is sent on the failure \
               channel as it is, its code kept";
            operation = Gather_limits_requested;
            frame =
              {
                channel = "gather:limits-requested";
                correlation_id = Some "c-1";
                payload = `Assoc [];
                scope = None;
              };
            handled =
              Some
                (Fails
                   {
                     fails =
                       `Assoc
                         [
                           ("code", `String "peer-unavailable");
                           ("message", `String "the engine has not connected");
                           ("details", `String "inference");
                         ];
                   });
            sends =
              Some
                {
                  channel = "gather:limits-failed";
                  correlation_id = Some "c-1";
                  payload =
                    `Assoc
                      [
                        ("code", `String "peer-unavailable");
                        ("message", `String "the engine has not connected");
                        ("details", `String "inference");
                      ];
                  scope = None;
                };
          };
          {
            why =
              "an error of the handler's language's own is sent on the failure \
               channel as a CommandError with its message";
            operation = Gather_limits_requested;
            frame =
              {
                channel = "gather:limits-requested";
                correlation_id = Some "c-1";
                payload = `Assoc [];
                scope = None;
              };
            handled = Some (Raises { raises = "the engine is unreachable" });
            sends =
              Some
                {
                  channel = "gather:limits-failed";
                  correlation_id = Some "c-1";
                  payload =
                    `Assoc [ ("message", `String "the engine is unreachable") ];
                  scope = None;
                };
          };
          {
            why =
              "a failure states again what its schema requires beyond \
               CommandError's, as the request states it";
            operation = Browse_directory_requested;
            frame =
              {
                channel = "browse:directory-requested";
                correlation_id = Some "c-1";
                payload =
                  `Assoc [ ("path", `String "docs"); ("sort", `String "name") ];
                scope = None;
              };
            handled =
              Some
                (Fails
                   {
                     fails =
                       `Assoc
                         [
                           ("code", `String "not-found");
                           ("message", `String "no such directory");
                         ];
                   });
            sends =
              Some
                {
                  channel = "browse:directory-failed";
                  correlation_id = Some "c-1";
                  payload =
                    `Assoc
                      [
                        ("code", `String "not-found");
                        ("message", `String "no such directory");
                        ("path", `String "docs");
                      ];
                  scope = None;
                };
          };
          {
            why =
              "an error of the handler's language's own states again what the \
               failure requires beyond CommandError's";
            operation = Browse_directory_requested;
            frame =
              {
                channel = "browse:directory-requested";
                correlation_id = Some "c-1";
                payload = `Assoc [ ("path", `String "docs") ];
                scope = None;
              };
            handled =
              Some (Raises { raises = "the directory could not be read" });
            sends =
              Some
                {
                  channel = "browse:directory-failed";
                  correlation_id = Some "c-1";
                  payload =
                    `Assoc
                      [
                        ("message", `String "the directory could not be read");
                        ("path", `String "docs");
                      ];
                  scope = None;
                };
          };
          {
            why =
              "a refused request is answered on the failure channel with its \
               first fault, and is never handed to the handler";
            operation = Browse_resource_requested;
            frame =
              {
                channel = "browse:resource-requested";
                correlation_id = Some "c-1";
                payload = `Assoc [];
                scope = None;
              };
            handled = None;
            sends =
              Some
                {
                  channel = "browse:resource-failed";
                  correlation_id = Some "c-1";
                  payload =
                    `Assoc
                      [
                        ( "message",
                          `String
                            "a frame on browse:resource-requested is not that \
                             channel's: it has no `payload.resourceId`" );
                      ];
                  scope = None;
                };
          };
          {
            why =
              "a refused request's failure states again what the failure \
               names, as the refused payload states it, and nothing else of it";
            operation = Browse_directory_requested;
            frame =
              {
                channel = "browse:directory-requested";
                correlation_id = Some "c-1";
                payload = `Assoc [ ("path", `String "docs"); ("sort", `Int 7) ];
                scope = None;
              };
            handled = None;
            sends =
              Some
                {
                  channel = "browse:directory-failed";
                  correlation_id = Some "c-1";
                  payload =
                    `Assoc
                      [
                        ( "message",
                          `String
                            "a frame on browse:directory-requested is not that \
                             channel's: its `payload.sort` is malformed" );
                        ("path", `String "docs");
                      ];
                  scope = None;
                };
          };
          {
            why =
              "a refused request that carried no correlation id is not answered";
            operation = Browse_resource_requested;
            frame =
              {
                channel = "browse:resource-requested";
                correlation_id = None;
                payload = `Assoc [];
                scope = None;
              };
            handled = None;
            sends = None;
          };
          {
            why =
              "a refused request that states no member the failure names is \
               not answered";
            operation = Browse_directory_requested;
            frame =
              {
                channel = "browse:directory-requested";
                correlation_id = Some "c-1";
                payload = `Assoc [ ("sort", `String "name") ];
                scope = None;
              };
            handled = None;
            sends = None;
          };
          {
            why =
              "a refused request whose member the failure names is not what \
               the failure allows is not answered";
            operation = Browse_directory_requested;
            frame =
              {
                channel = "browse:directory-requested";
                correlation_id = Some "c-1";
                payload = `Assoc [ ("path", `Int 7) ];
                scope = None;
              };
            handled = None;
            sends = None;
          };
        ];
    }
