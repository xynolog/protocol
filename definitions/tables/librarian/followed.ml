open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Librarian_followed

let v =
  Author.table "librarian" "followed" ~stamp
    {
      comment =
        "AUTHORITY for the signals a Librarian follows (LIBRARIAN.md § What it \
         answers, § The two waits). Following a signal is naming its channel \
         on the Librarian's stream and noting each frame of it the moment it \
         is delivered, behind no request, as how far another service's store \
         has got for a resource; a signal whose payload is not its channel's \
         is logged and passed by. `signals` is each channel it follows, a \
         channel of bus/registry.json, and none is a recorded event. It \
         follows no other.";
      signals = [ "weave:applied"; "smelt:settled" ];
    }
