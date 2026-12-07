open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "TraceCarrier"
    (Author.schema ~title:"TraceCarrier"
       ~description:
         "A W3C trace context, as a relayed frame's trace field carries it \
          (definitions/tables/bus/registry.ml `trace`) and a held job states \
          it as its `trace`: the trace a frame was sent under, so its reader's \
          work is recorded in the same trace."
       ~type_:[ Object ]
       ~properties:
         [
           ( "traceparent",
             Author.schema
               ~description:
                 "W3C `traceparent` (`00-<traceId>-<spanId>-<flags>`)."
               ~type_:[ String ] ~min_length:1 () );
           ( "tracestate",
             Author.schema
               ~description:"W3C `tracestate`, when the trace has one."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "traceparent" ] ~additional_properties:(Boolean_schema false)
       ())
