open Xynolog_protocol_schema

let v =
  Author.component "JobAppendOk"
    (Author.schema
       ~description:
         "The Archivist's answer to `job:append`, matched to it by \
          correlationId."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Job_append_ok_response.v) () );
         ]
       ~required:[ "response" ] ())
