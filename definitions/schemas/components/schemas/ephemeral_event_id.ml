open Xynolog_protocol_schema

let v =
  Author.component "EphemeralEventId"
    (Author.schema
       ~description:
         "`e-<publishId>` — the id of any other frame, given once when the \
          frame is published: the same on every connection that carries it, \
          through every replica, so a copy arriving on two connections (a \
          reconnect overlap) dedups. Never a resumption watermark."
       ~type_:[ String ] ~pattern:"^e-[^:]+$" ())
