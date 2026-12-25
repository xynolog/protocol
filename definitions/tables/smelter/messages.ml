open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Smelter_messages

let v =
  Author.table "smelter" "messages" ~stamp
    {
      comment =
        "The words of the messages the Smelter logs that a reader of its \
         output relies on (SMELTER.md), word for word. A text's `{name}` is \
         filled as the row's `situation` says, and nothing else in it varies. \
         `logged` is each message the Smelter logs, at its `level`, with the \
         facts named in `fields`, each of the form given, and the facts named \
         in `carries` beside them.";
      logged =
        [
          {
            name = "not-indexed";
            level = Warn;
            situation =
              "A resource the Smelter decided not to index (SMELTER.md § What \
               it decides): `{resourceId}` is the resource, `{reason}` the \
               `reason` its `smelt:settled` carries, `{mediaType}` the media \
               type its bytes were read as, and `{checksum}` the checksum of \
               those bytes.";
            message = "Smelter did not index resource";
            fields =
              [
                ("resourceId", "{resourceId}");
                ("reason", "{reason}");
                ("contentType", "{mediaType}");
                ("contentChecksum", "{checksum}");
              ];
            carries = [];
          };
          {
            name = "content-unread";
            level = Warn;
            situation =
              "A resource whose bytes the Smelter could not read (SMELTER.md § \
               What it decides): `{resourceId}` is the resource. `error` says \
               why.";
            message = "Smelter could not read resource content";
            fields = [ ("resourceId", "{resourceId}") ];
            carries = [ "error" ];
          };
          {
            name = "event-failed";
            level = Error;
            situation =
              "An event the Smelter could not apply because its embedding \
               provider failed a request (SMELTER.md § The embedding \
               provider): `{resourceId}` is the event's resource, `{provider}` \
               the provider's `type` (EmbeddingConfig), `{model}` the model it \
               was asked for, and `{status}` the status it answered with. \
               `slice` is which request of the batch it was, and `error` says \
               why.";
            message = "Smelter failed to process event";
            fields =
              [
                ("resourceId", "{resourceId}");
                ("provider", "{provider}");
                ("model", "{model}");
                ("status", "{status}");
              ];
            carries = [ "slice"; "error" ];
          };
        ];
    }
