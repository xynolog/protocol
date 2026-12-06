open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "FrameRefusal"
    (Author.schema ~title:"FrameRefusal"
       ~description:
         "A frame refused, given to its readers in its place: by its \
          transport, for its first fault as BusFrame, or by its channel's \
          typed read, for its payload's first fault as its channel's \
          (contract/TRANSPORT-CONTRACT.md § Frames). A transport's own, never \
          on the wire."
       ~type_:[ Object ]
       ~properties:
         [
           ( "channel",
             Author.schema ~description:"The channel the frame names."
               ~type_:[ String ] ~min_length:1 () );
           ( "member",
             Author.schema
               ~ref_:(Author.ref_at Fault.v "/properties/member")
               ~description:
                 "The way from the frame to its first fault; a fault of its \
                  payload is within `payload`."
               () );
           ( "reason",
             Author.schema ~ref_:(Author.ref_at Fault.v "/properties/reason") ()
           );
           ( "payload",
             Author.schema
               ~comment:
                 "The frame's payload as it came, the gateway's stamps and \
                  all; absent when the frame carried none, and when the frame \
                  holds a number no double holds, whatever it is refused for, \
                  since no SDK can give that payload as it came: JSON, as it \
                  is given."
               () );
           ( "scope",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The resource whose scope it was delivered on; absent when it \
                  names none."
               () );
           ( "correlationId",
             Author.schema
               ~ref_:(Author.ref_at Bus_frame.v "/properties/correlationId")
               ~description:
                 "The frame's correlation id, when it carries one BusFrame \
                  allows: a request awaiting the reply it names is told of the \
                  refusal at once."
               () );
         ]
       ~required:[ "channel"; "member"; "reason" ]
       ~additional_properties:(Boolean_schema false) ())
