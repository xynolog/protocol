open Xynolog_protocol_schema

let v =
  Author.component "WeaveApplied"
    (Author.schema
       ~description:
         "The payload of `weave:applied`: the Weaver has applied a resource's \
          events to the graph up to this sequence number. Emitted after \
          applying an event, or a batch's last event."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource whose events were applied." () );
           ( "sequenceNumber",
             Author.schema
               ~description:
                 "The resource-stream sequence of the last applied event."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "resourceId"; "sequenceNumber" ]
       ())
