open Xynolog_protocol_schema

let v =
  Author.component "ConversationRunState"
    (Author.schema
       ~description:
         "How a run stands: `answered`, once a turn has its answer; `failed` \
          or `stopped`, as it was ended; and `open` until then. An open run is \
          under way, or was cut off, and nothing in the record tells the two \
          apart."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "open";
           String_literal "answered";
           String_literal "failed";
           String_literal "stopped";
         ]
       ())
