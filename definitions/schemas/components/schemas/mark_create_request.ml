open Xynolog_protocol_schema

let v =
  Author.component "MarkCreateRequest"
    (Author.schema
       ~description:
         "Raw annotation creation intent — bus handler assembles the W3C \
          annotation"
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "request",
             Author.schema ~ref_:(Author.ref Create_annotation_request.v) () );
           Instrument.on_command;
         ]
       ~required:[ "resourceId"; "request" ]
       ())
