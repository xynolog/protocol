open Xynolog_protocol_schema

let v =
  Author.component "BusPingMessage"
    (Author.schema
       ~description:
         "The heartbeat: `event: ping` with an empty `data:` line. The first \
          is written once the stream has caught up (after any replay), then \
          one every `x-xynolog-limits.heartbeatSeconds`. It carries no id, so \
          it never disturbs a client's last-seen ids."
       ~type_:[ Object ]
       ~properties:
         [
           ( "event",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "ping" ] ()
           );
           ("data", Author.schema ~type_:[ String ] ~max_length:0 ());
         ]
       ~required:[ "event"; "data" ]
       ~additional_properties:(Boolean_schema false) ())
