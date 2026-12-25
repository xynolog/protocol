open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Weaver_folded

let v =
  Author.table "weaver" "folded" ~stamp
    {
      comment =
        "The events of the record a Weaver's fold applies (WEAVER.md § The \
         fold). Applying an event is changing the graph as WEAVER.md § The \
         fold says that event changes it, and as \
         definitions/tables/weaver/fold_cases.ml states it. `follows` is the \
         logs it follows, by what they are of, and `events` each event the \
         fold applies, a recorded event of definitions/tables/bus/registry.ml \
         (a `storedEvent` channel) in a log of a kind it follows. Every other \
         event of a log it follows is taken as nothing: it changes nothing in \
         the graph, and its cursor passes it.";
      follows = [ Resource; Conversation ];
      events =
        [
          "yield:created";
          "mark:archived";
          "mark:unarchived";
          "mark:added";
          "mark:removed";
          "mark:body-updated";
          "mark:entity-tag-added";
          "mark:entity-tag-removed";
          "yield:turn-added";
          "conversation:run-started";
        ];
    }
