open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Steward_followed

let v =
  Author.table "steward" "followed" ~stamp
    {
      comment =
        "The events of the record that have the Steward look at a resource \
         (STEWARD.md § When it looks): each that may have given it a text, \
         taken one from it, changed its display, or brought it in or out of \
         the archive. An event is a reason to look at the resource it names, \
         and nothing it says is acted on. One that is missed is made up for by \
         the next look at everything.";
      events =
        [
          "yield:created";
          "yield:cloned";
          "yield:updated";
          "yield:representation-added";
          "yield:representation-removed";
          "mark:archived";
          "mark:unarchived";
        ];
    }
