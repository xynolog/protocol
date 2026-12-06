open Xynolog_protocol_schema

let v =
  Author.component "EventMetadata"
    (Author.schema
       ~description:
         "Metadata added at persistence time. Part of every StoredEvent. \
          Integrity is provided by git at the commit level (when gitSync is \
          enabled), not by in-event metadata fields."
       ~type_:[ Object ]
       ~properties:
         [
           ( "sequenceNumber",
             Author.schema
               ~description:
                 "Monotonic position in the event log (ordering authority)"
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "sequenceNumber" ] ())
