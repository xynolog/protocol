open Xynolog_protocol_schema

let v =
  Author.component "MarkCreateRequest"
    (Author.schema
       ~description:
         "Raw annotation creation intent — bus handler assembles the W3C \
          annotation"
       ~type_:[ Object ]
       ~properties:
         ([
            ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
            ( "request",
              Author.schema ~ref_:(Author.ref Create_annotation_request.v) () );
            Instrument.on_command;
          ]
         @ Job_attempt.cited
             "The job this annotation is written for. The knowledge base takes \
              it from the job's holder alone, and records whoever the job is \
              for as who asked for it. Absent when the sender writes on their \
              own account.")
       ~required:[ "resourceId"; "request" ]
       ())
