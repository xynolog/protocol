open Xynolog_protocol_schema

let v =
  Author.component "MarkCreateOk"
    (Author.schema
       ~description:
         "Success reply after creating an annotation, matched to the \
          originating command by correlationId."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Mark_create_ok_response.v) () );
         ]
       ~required:[ "response" ] ())
