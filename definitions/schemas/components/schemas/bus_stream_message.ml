open Xynolog_protocol_schema

let v =
  Author.component "BusStreamMessage"
    (Author.schema
       ~description:
         "Every message the bus stream carries. A client ignores an `event` it \
          does not know; the gateway writes no other."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Bus_event_message.v) ();
           Author.schema ~ref_:(Author.ref Bus_ping_message.v) ();
         ]
       ())
