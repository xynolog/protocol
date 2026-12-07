open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "FrameRefusalReason"
    (Author.schema ~title:"FrameRefusalReason"
       ~description:
         "Why a reader refused a frame, for its first fault: `lacks`, a member \
          it lacks; `malformed`, a member that is not of its shape. A reader's \
          rule (definitions/tables/bus/frame_cases.ml)."
       ~type_:[ String ]
       ~enum:[ String_literal "lacks"; String_literal "malformed" ]
       ())
