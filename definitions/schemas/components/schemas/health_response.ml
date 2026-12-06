open Xynolog_protocol_schema

let v =
  Author.component "HealthResponse"
    (Author.schema
       ~description:
         "Liveness: the process is up and serving. It asks nothing of the \
          Archivist or the broker — a gateway that cannot reach them refuses \
          to start, so one that answers here got past both at boot."
       ~type_:[ Object ]
       ~properties:
         [
           ("status", Author.schema ~type_:[ String ] ());
           ("message", Author.schema ~type_:[ String ] ());
           ("version", Author.schema ~type_:[ String ] ());
           ("timestamp", Author.schema ~type_:[ String ] ());
         ]
       ~required:[ "status"; "message"; "version"; "timestamp" ]
       ())
