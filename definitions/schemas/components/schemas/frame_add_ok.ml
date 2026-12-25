open Xynolog_protocol_schema

let v =
  Author.component "FrameAddOk"
    (Author.schema
       ~description:
         "Success reply to a command that adds to the KB's vocabulary, matched \
          to the originating command by correlationId."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Frame_add_ok_response.v) () );
         ]
       ~required:[ "response" ] ())
