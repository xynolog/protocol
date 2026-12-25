open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "ArchivistStreamsResponse"
    (Author.schema
       ~description:
         "Every stream of the event log that holds an event, of whatever kind, \
          each by its name with the sequence number of its last event, in no \
          order: the Archivist's answer to `GET /events`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "streams",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Archivist_stream.v) ())
               () );
         ]
       ~required:[ "streams" ] ~additional_properties:(Boolean_schema false) ())
