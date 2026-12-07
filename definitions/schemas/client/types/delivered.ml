open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "Delivered"
    (Author.schema ~title:"Delivered"
       ~description:
         "A frame delivered on a channel, its payload a P, what the channel \
          carries: with its envelope, who emitted it and the trace its \
          reader's work continues, each absent where there is none."
       ~type_:[ Object ]
       ~properties:
         [
           ( "payload",
             Author.schema
               ~description:
                 "The frame's payload, as its channel's typed read gives it."
               ~type_parameter:"P" () );
           ( "correlationId",
             Author.schema
               ~ref_:(Author.ref_at Bus_frame.v "/properties/correlationId")
               () );
           ( "scope",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The resource scope it was published on; absent when it names \
                  none."
               () );
           ( "userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Who emitted it: the user the gateway stamped on its payload \
                  (definitions/tables/bus/registry.ml `stamps`)."
               () );
           ( "trace",
             Author.schema
               ~ref_:(Author.ref Trace_carrier.v)
               ~description:
                 "The trace its reader's work continues: the trace it was sent \
                  under (definitions/tables/bus/registry.ml `trace`). A frame \
                  sent under no trace is received in a `bus.recv:{channel}` \
                  span with no parent \
                  (definitions/tables/sdk_telemetry/telemetry.ml), and its \
                  trace is that span's when the installed OpenTelemetry tracer \
                  records it; it is absent when no tracer is installed or the \
                  sampler drops the span, since a trace nothing recorded has \
                  nothing to join. A held job is the exception: it always \
                  states a trace (WORKER-CONTRACT T1)."
               () );
         ]
       ~required:[ "payload" ] ~additional_properties:(Boolean_schema false)
       ~type_parameters:[ "P" ] ())
