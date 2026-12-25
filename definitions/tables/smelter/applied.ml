open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Smelter_applied

let v =
  Author.table "smelter" "applied" ~stamp
    {
      comment =
        "The events of the record a Smelter applies (SMELTER.md § What it \
         follows, § What each event does). Applying an event is doing to the \
         index, and to the anchored-text store, what SMELTER.md § What each \
         event does says that event does, as the Smelter takes its resource's \
         log in order. `follows` is the logs it follows, by what they are of, \
         and `events` each event it applies, a recorded event of \
         definitions/tables/bus/registry.ml (a `storedEvent` channel) in a log \
         of a kind it follows. Every other event of a log it follows is taken \
         as nothing: it changes nothing, is not counted among the events \
         processed, and its cursor passes it.";
      follows = [ Resource ];
      events =
        [
          "yield:created";
          "yield:cloned";
          "yield:updated";
          "yield:representation-added";
          "mark:archived";
          "mark:unarchived";
          "mark:added";
          "mark:body-updated";
          "mark:removed";
          "mark:entity-tag-added";
          "mark:entity-tag-removed";
        ];
    }
