open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "ArchivistEventsResponse"
    (Author.schema
       ~description:
         "A page of one stream's events from one sequence number, inclusive, \
          in log order, and the sequence number of the stream's last event: \
          the Archivist's answer to `GET /events/` and a stream's name."
       ~type_:[ Object ]
       ~properties:
         [
           ( "events",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Stored_event_response.v) ())
               () );
           ( "lastSequence",
             Author.schema
               ~description:
                 "The sequence number of the stream's last event when it was \
                  read: 0 for a stream with none, and for one that is not \
                  there. More events follow the page while its last event's \
                  number is below it."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "events"; "lastSequence" ]
       ())
