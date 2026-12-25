open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "ArchivistStream"
    (Author.schema
       ~description:
         "One stream of the record, by its name, and where it stands: the \
          sequence number of its last event."
       ~type_:[ Object ]
       ~properties:
         [
           ("name", Author.schema ~ref_:(Author.ref Archivist_stream_name.v) ());
           ( "lastSequence",
             Author.schema
               ~description:
                 "The sequence number of the stream's last event when it was \
                  read."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "name"; "lastSequence" ]
       ~additional_properties:(Boolean_schema false) ())
