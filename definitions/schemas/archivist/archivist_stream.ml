open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "ArchivistStream"
    (Author.schema
       ~description:
         "One stream of the event log, and where it stands: the resource it is \
          of, or `__system__` for the knowledge base's own, and the sequence \
          number of its last event."
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "lastSequence",
             Author.schema
               ~description:
                 "The sequence number of the stream's last event when it was \
                  read: 0 for a stream with none."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "resourceId"; "lastSequence" ]
       ~additional_properties:(Boolean_schema false) ())
